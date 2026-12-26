# HTMLParser

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The WHATWG HTML parser, [section 13.2 of the HTML standard](https://html.spec.whatwg.org/multipage/parsing.html): the tokenizer, which turns already-decoded text into tokens and parse errors, and the tree construction stage, which turns tokens into tree-construction events.
The events are not DOM nodes, so this package does not depend on the DOM package; a later glue package applies them to a real DOM.
Decoding bytes into text (encoding sniffing, `<meta charset>` prescan) is another package's job.
Running scripts, `document.write()`, and incremental input are not built; the seams for them are described under Tree construction.

## Contract

Exposed to other packages.
All are `Sendable` value types.

- `HTMLTokenizer`: created from a `String` holding the whole document, or with `init(utf16:)` from UTF-16 code units that may hold lone surrogates (a script's string).
  `nextToken()` returns one `HTMLToken` per call and `nil` after the end-of-file token.
  `takeParseErrors()` drains the errors found so far.
- The hooks tree construction needs: `switchState(to:)` with an `HTMLTokenizerState` (data, RCDATA, RAWTEXT, script data, PLAINTEXT, CDATA section), `lastStartTagName` (the appropriate end tag check), and `isCDATASectionAllowed` (whether `<![CDATA[` opens a CDATA section).
- `HTMLToken`: `character`, `comment`, `doctype`, `endOfFile`, `endTag`, `processingInstruction`, `startTag`.
- `HTMLAttribute`, `HTMLDoctype`: the data carried by start tag and DOCTYPE tokens.
- `HTMLParseError`: an `HTMLParseErrorCode` (the specification's code, as a string) with a one-based line and column.
- `HTMLTreeBuilder`, `HTMLTreeEvent`, and the plain data the events carry: see Tree construction.
- `HTMLSanitizerConfiguration`, the protocol a parser sanitizer configuration conforms to, and `HTMLSanitizerAction`: see Sanitizing.
- `HTMLNamedCharacterReferences.characters(named:)`: the named character references table's names that end in `;`, looked up without it, for DocumentParser to give XHTML and MathML documents through XMLSyntax.

Consumed from other packages: Infra's code point classes, which are inlinable so the tokenizer's per-code-point tests cost no call.

## Tree construction

`HTMLTreeBuilder` runs the tree construction stage (section 13.2.6) over the tokens of a tokenizer it owns: every insertion mode, the stack of open elements, the list of active formatting elements, the adoption agency algorithm, foster parenting, templates, foreign content, and fragment parsing.
It never touches a DOM: whatever the specification says to do to the document comes out as an `HTMLTreeEvent`, and a consumer applies the events to whatever tree it has.
Applying every event in order builds exactly the tree the specification builds.

### Driving it

- `HTMLTreeBuilder(_ text:, isScriptingEnabled:, isIframeSrcdoc:)` parses a whole document.
  The scripting flag decides how `<noscript>` is parsed.
  An iframe srcdoc document is never put in quirks or limited-quirks mode, and a missing DOCTYPE is not a parse error in one.
- `HTMLTreeBuilder(fragment:context:isScriptingEnabled:)` runs the fragment parsing algorithm (`innerHTML`).
  `HTMLFragmentContext` describes the context element as plain data: namespace, local name, attributes, whether it is or is inside a `form`, and its document's mode.
- `HTMLTreeBuilder(plainText:)` parses a text file as the standard's page load processing model for text files does: as if a `pre` start tag and a line feed came first, then the whole text in the PLAINTEXT state, so the document's body is one `pre` holding the text.
  With no DOCTYPE, the document is in quirks mode, as the standard's steps give.
- `nextEvent()` returns one event per call and `nil` after `.finish`.
  The builder reads a token only when it has no event left to hand out.
- `takeParseErrors()` drains the tokenizer's errors and tree construction's own, in the order found.

### The events

- `HTMLNodeID` names a node.
  `HTMLNodeID.document` is the document, or the consumer's fragment root when parsing a fragment; it exists before the first event.
  The builder hands out the others in increasing order.
  Only elements and template contents get one: nothing else is ever named again.
- `HTMLInsertionPoint` is a `parent` and an optional `before` sibling (`nil` means last child).
  `before` is only set by foster parenting, and names a `table`.
- `.createElement(id, HTMLElementDescription)`: namespace (`HTMLNamespace`: html, mathML, svg), local name, attributes (`HTMLTreeAttribute`: optional `HTMLAttributeNamespace`, optional prefix, local name, value), the `HTMLSourcePosition` of the start tag's `<` (`nil` for an implied or reopened element), and `formOwner`.
  Names and attributes already have the foreign content adjustments (`foreignObject`, `viewBox`, `xlink:href` in the XLink namespace).
  The element is not in the tree yet.
- `.createTemplateContents(id, template:)`: follows the `createElement` of an HTML `template`.
  What is parsed inside the template is inserted into this node.
- `.insert(id, into:)`: put an element into the tree.
  If it was already in the tree, a `.remove(id)` came first.
- `.insertText(text, into:)`: append to the text node just before the insertion point if there is one, otherwise insert a new text node.
  Consecutive characters that go to the same place are one event.
- `.insertComment(data, into:)`, `.insertProcessingInstruction(target:data:into:)`, `.insertDocumentType(name:publicIdentifier:systemIdentifier:)` (always appended to the document).
- `.addAttributes(attributes, element:)`: the attributes of a repeated `<html>` or `<body>` that the element did not have.
- `.moveChildren(from:into:)` and `.remove(id)`: the adoption agency algorithm, and `<frameset>` replacing `<body>`.
- `.setDocumentMode(mode)`: quirks or limited quirks, at most once, before any element.
  No event means no-quirks.
- `.closeElement(id)`: the element left the stack of open elements; the specification "finishes parsing its children" here.
  It can happen twice for `head`, and the element can still be named afterwards.
- `.runScript(id)`: a `</script>` end tag closed this script (HTML or SVG).
  It is the last event of its token, so a consumer that stops pulling here has paused the parser right after the end tag.
  A fragment parser sends it too; whether a script in a fragment runs is the consumer's decision.
- `.finish`: the last event.

### What the consumer does

- Keeps the map from `HTMLNodeID` to its own nodes.
- Does the DOM side of element creation: custom elements, the form owner checks that need the tree (`formOwner` is the form element pointer when the parser's side of the conditions holds), reset algorithms, and reading `<meta charset>`.
- Merges text with the preceding text node on `.insertText`.
- Runs "children parsed" steps on `.closeElement`, such as copying the selected `option` into `<selectedcontent>`.

The reference consumer is `TreeRecorder` in the tests: about a hundred lines that apply the events to a plain tree.
It refuses an event that breaks the contract (an unknown node, a node inserted while it is still in the tree).

### Sanitizing

Both initializers take an optional `sanitizer`, the parser's [parser sanitizer configuration](https://html.spec.whatwg.org/multipage/parsing.html#parser-sanitizer-configuration), and the builder asks it what the HTML Standard's tree construction steps ask.
WebSecurity's `SanitizerConfig` answers the questions; the page glue makes it conform, so this package depends on nothing new.

- `.createElement` carries only the attributes the configuration allows, and so does `.addAttributes` for a repeated `<html>` or `<body>`.
  The builder remembers the token's attributes, which the adoption agency algorithm and the Noah's Ark clause compare.
- An element the configuration removes or replaces with its children is created and pushed on the stack of open elements as usual, but never inserted.
  What is parsed inside a removed element goes into it, out of the tree; what is parsed inside a replaced element is redirected, through the insertion target redirection map, to where the element would have gone.
  So the text either side of a removed or replaced element arrives as two `.insertText` events into the same place, and the consumer's merging joins them.
- A replaced `form` is nobody's `formOwner`.
- Comments and processing instructions the configuration does not allow get no event.
- The adoption agency algorithm follows the standard's sanitizer steps, including its pending redirects.

### What is not built

- Script execution and `document.write()`: the builder stops at `.runScript`, but nothing can feed it more input yet.
  That needs incremental input in the tokenizer ("append more text", "no more input").
- A way for the consumer to tell the builder that a script moved a node.
  The builder answers "does the table have a parent" from its own bookkeeping.
- Declarative shadow roots (`<template shadowrootmode>`), `<template for>` patching, and speculative parsing.
- The document's "parser cannot change the mode" flag.
  The specification defines it, initially false, and nothing in the HTML standard sets it; when something does, it is one more initializer argument next to `isIframeSrcdoc`.
- A nesting depth limit.
  Searching the stack of open elements is linear in its depth, so markup nested tens of thousands deep is slow.

## Layout

- One file per group of related tokenizer states: `HTMLTokenizer+Text.swift`, and so on.
  Each state is one function named after the specification's state, with a link to it.
- `HTMLTokenizer+State.swift` lists the groups and dispatches to them.
- `InputStream.swift` is the preprocessed input: newline normalization, lookahead, and line and column numbers.
- `NamedCharacterReferences/` holds the named character reference table, one generated file per first letter.
  Regenerate it with `rv run script/generate-named-character-references`; do not edit the files.
- `TreeConstruction/` holds tree construction.
  The public types are one per file.
  `HTMLTreeBuilder.swift` has the state, the token loop, and the dispatcher.
  Each insertion mode, or small group of related modes, is an extension in its own file (`HTMLTreeBuilder+InHead.swift`), one function per mode named `process<Mode>`, with a link to the specification.
  "In body" is spread over `+InBody` and one file per kind of tag.
- The shared algorithms are in `+Insertion` (creating and inserting nodes, pending text, foster parenting), `+OpenElements`, `+Scope`, `+ActiveFormatting`, and `+AdoptionAgency`.
  `ElementNames.swift` and `ForeignNames.swift` hold the specification's lists of names, and `DoctypeQuirks.swift` the quirks mode table.

## Conformance

Two suites, both pinned in `script/bootstrap`:

- [html5lib-tests](https://github.com/html5lib/html5lib-tests) `tokenizer/*.test`, fetched to `Suites/html5lib-tests`.
- The html5lib tree-construction tests, `html/syntax/parsing/resources/*.dat` in [web-platform-tests](https://github.com/web-platform-tests/wpt), fetched to `Suites/wpt`. html5lib-tests moved them there in June 2026.

How they are run:

- `script/bootstrap` fetches the suites.
  `script/test` runs them along with the unit tests.
- `Tests/ExpectedFailures/<suite>/<path>.txt` lists the tests of one upstream file that are expected to fail, one per line.
  No file means no expected failures.
- The ratchets are `HTML5LibTokenizerTests` and `HTML5LibTreeConstructionTests`, on ConformanceRunner.
  They fail when a test fails that is not listed, and when a listed test passes.
  The lists only shrink.
- After making tests pass, drop them from the lists with `CONFORMANCE_RATCHET=tighten script/test`.
  `CONFORMANCE_VERBOSE=1 script/test` prints what each failing test produced next to what it expected.
  ConformanceRunner's `AGENT.md` has the rest of the switches.
- The tokenizer ratchet reports one result per upstream file under the name `html5lib tokenizer`.
  The tree-construction ratchet reports none: `DocumentParser` reports that row.

Tokenizer:

- A line is the test's index in the file, the initial state, and the description.
- A test passes when the tokens and the parse errors (code, line, and column, in order) all match.
- `xmlViolation.test` is not run.
  It tests the optional coercion of a DOM into an XML infoset, which is not tokenization.
- A test runs once per initial state.
  `doubleEscaped` tests run through `HTMLTokenizer(utf16:)`, since their escapes can name a lone surrogate.
  The ones that do not pass are explained under Decisions; how many pass is on [the conformance site's HTML page](https://oncemoreintotheabyss.github.io/browser/spec/html/).

Tree construction:

- A line is the test's index in the file, the scripting flag, and the first line of the input.
- A test runs with scripting off and with scripting on, unless it says `#script-off` or `#script-on`.
  `#document-fragment` tests run through fragment parsing with the named context element.
- `TreeRecorder` applies the events to a plain tree, `HTML5LibTreeSerializer` writes it in the suite's format, and the test passes when that text equals `#document`.
  Parse errors are not compared.
- `eventsApplyInEveryContext` parses every input of the suite as a fragment in sixteen different contexts.
  It has no expected trees; it checks that the parser reaches the end and never breaks the event contract.
- Every file passes in full except `webkit02.dat` (the four `selectedcontent` tests) and the four `scripted_*.dat` files (they need a script to run during parsing).
  Both are explained under Decisions.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
