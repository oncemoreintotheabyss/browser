# HTMLParser

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The WHATWG HTML parser, [section 13.2 of the HTML standard](https://html.spec.whatwg.org/multipage/parsing.html): the tokenizer, which turns already-decoded text into tokens and parse errors, and the tree construction stage, which turns tokens into tree-construction events. The events are not DOM nodes, so this package does not depend on the DOM package; a later glue package applies them to a real DOM. Decoding bytes into text (encoding sniffing, `<meta charset>` prescan) is another package's job. Running scripts, `document.write()`, and incremental input are not built; the seams for them are described under Tree construction.

## Contract

Exposed to other packages. All are `Sendable` value types.

- `HTMLTokenizer`: created from a `String` holding the whole document, or with `init(utf16:)` from UTF-16 code units that may hold lone surrogates (a script's string). `nextToken()` returns one `HTMLToken` per call and `nil` after the end-of-file token. `takeParseErrors()` drains the errors found so far.
- The hooks tree construction needs: `switchState(to:)` with an `HTMLTokenizerState` (data, RCDATA, RAWTEXT, script data, PLAINTEXT, CDATA section), `lastStartTagName` (the appropriate end tag check), and `isCDATASectionAllowed` (whether `<![CDATA[` opens a CDATA section).
- `HTMLToken`: `character`, `comment`, `doctype`, `endOfFile`, `endTag`, `processingInstruction`, `startTag`.
- `HTMLAttribute`, `HTMLDoctype`: the data carried by start tag and DOCTYPE tokens.
- `HTMLParseError`: an `HTMLParseErrorCode` (the specification's code, as a string) with a one-based line and column.
- `HTMLTreeBuilder`, `HTMLTreeEvent`, and the plain data the events carry: see Tree construction.

Consumed from other packages: nothing.

## Tree construction

`HTMLTreeBuilder` runs the tree construction stage (section 13.2.6) over the tokens of a tokenizer it owns: every insertion mode, the stack of open elements, the list of active formatting elements, the adoption agency algorithm, foster parenting, templates, foreign content, and fragment parsing. It never touches a DOM: whatever the specification says to do to the document comes out as an `HTMLTreeEvent`, and a consumer applies the events to whatever tree it has. Applying every event in order builds exactly the tree the specification builds.

### Driving it

- `HTMLTreeBuilder(_ text:, isScriptingEnabled:, isIframeSrcdoc:)` parses a whole document. The scripting flag decides how `<noscript>` is parsed. An iframe srcdoc document is never put in quirks or limited-quirks mode, and a missing DOCTYPE is not a parse error in one.
- `HTMLTreeBuilder(fragment:context:isScriptingEnabled:)` runs the fragment parsing algorithm (`innerHTML`). `HTMLFragmentContext` describes the context element as plain data: namespace, local name, attributes, whether it is or is inside a `form`, and its document's mode.
- `HTMLTreeBuilder(plainText:)` parses a text file as the standard's page load processing model for text files does: as if a `pre` start tag and a line feed came first, then the whole text in the PLAINTEXT state, so the document's body is one `pre` holding the text. With no DOCTYPE, the document is in quirks mode, as the standard's steps give.
- `nextEvent()` returns one event per call and `nil` after `.finish`. The builder reads a token only when it has no event left to hand out.
- `takeParseErrors()` drains the tokenizer's errors and tree construction's own, in the order found.

### The events

- `HTMLNodeID` names a node. `HTMLNodeID.document` is the document, or the consumer's fragment root when parsing a fragment; it exists before the first event. The builder hands out the others in increasing order. Only elements and template contents get one: nothing else is ever named again.
- `HTMLInsertionPoint` is a `parent` and an optional `before` sibling (`nil` means last child). `before` is only set by foster parenting, and names a `table`.
- `.createElement(id, HTMLElementDescription)`: namespace (`HTMLNamespace`: html, mathML, svg), local name, attributes (`HTMLTreeAttribute`: optional `HTMLAttributeNamespace`, optional prefix, local name, value), the `HTMLSourcePosition` of the start tag's `<` (`nil` for an implied or reopened element), and `formOwner`. Names and attributes already have the foreign content adjustments (`foreignObject`, `viewBox`, `xlink:href` in the XLink namespace). The element is not in the tree yet.
- `.createTemplateContents(id, template:)`: follows the `createElement` of an HTML `template`. What is parsed inside the template is inserted into this node.
- `.insert(id, into:)`: put an element into the tree. If it was already in the tree, a `.remove(id)` came first.
- `.insertText(text, into:)`: append to the text node just before the insertion point if there is one, otherwise insert a new text node. Consecutive characters that go to the same place are one event.
- `.insertComment(data, into:)`, `.insertProcessingInstruction(target:data:into:)`, `.insertDocumentType(name:publicIdentifier:systemIdentifier:)` (always appended to the document).
- `.addAttributes(attributes, element:)`: the attributes of a repeated `<html>` or `<body>` that the element did not have.
- `.moveChildren(from:into:)` and `.remove(id)`: the adoption agency algorithm, and `<frameset>` replacing `<body>`.
- `.setDocumentMode(mode)`: quirks or limited quirks, at most once, before any element. No event means no-quirks.
- `.closeElement(id)`: the element left the stack of open elements; the specification "finishes parsing its children" here. It can happen twice for `head`, and the element can still be named afterwards.
- `.runScript(id)`: a `</script>` end tag closed this script (HTML or SVG). It is the last event of its token, so a consumer that stops pulling here has paused the parser right after the end tag. A fragment parser sends it too; whether a script in a fragment runs is the consumer's decision.
- `.finish`: the last event.

### What the consumer does

- Keeps the map from `HTMLNodeID` to its own nodes.
- Does the DOM side of element creation: custom elements, the form owner checks that need the tree (`formOwner` is the form element pointer when the parser's side of the conditions holds), reset algorithms, and reading `<meta charset>`.
- Merges text with the preceding text node on `.insertText`.
- Runs "children parsed" steps on `.closeElement`, such as copying the selected `option` into `<selectedcontent>`.

The reference consumer is `TreeRecorder` in the tests: about a hundred lines that apply the events to a plain tree. It refuses an event that breaks the contract (an unknown node, a node inserted while it is still in the tree).

### What is not built

- Script execution and `document.write()`: the builder stops at `.runScript`, but nothing can feed it more input yet. That needs incremental input in the tokenizer ("append more text", "no more input").
- A way for the consumer to tell the builder that a script moved a node. The builder answers "does the table have a parent" from its own bookkeeping.
- The sanitizer, declarative shadow roots (`<template shadowrootmode>`), `<template for>` patching, and speculative parsing.
- The document's "parser cannot change the mode" flag. The specification defines it, initially false, and nothing in the HTML standard sets it; when something does, it is one more initializer argument next to `isIframeSrcdoc`.
- A nesting depth limit. Searching the stack of open elements is linear in its depth, so markup nested tens of thousands deep is slow.

## Layout

- One file per group of related tokenizer states: `HTMLTokenizer+Text.swift`, and so on. Each state is one function named after the specification's state, with a link to it.
- `HTMLTokenizer+State.swift` lists the groups and dispatches to them.
- `InputStream.swift` is the preprocessed input: newline normalization, lookahead, and line and column numbers.
- `NamedCharacterReferences/` holds the named character reference table, one generated file per first letter. Regenerate it with `rv run script/generate-named-character-references`; do not edit the files.
- `TreeConstruction/` holds tree construction. The public types are one per file. `HTMLTreeBuilder.swift` has the state, the token loop, and the dispatcher. Each insertion mode, or small group of related modes, is an extension in its own file (`HTMLTreeBuilder+InHead.swift`), one function per mode named `process<Mode>`, with a link to the specification. "In body" is spread over `+InBody` and one file per kind of tag.
- The shared algorithms are in `+Insertion` (creating and inserting nodes, pending text, foster parenting), `+OpenElements`, `+Scope`, `+ActiveFormatting`, and `+AdoptionAgency`. `ElementNames.swift` and `ForeignNames.swift` hold the specification's lists of names, and `DoctypeQuirks.swift` the quirks mode table.

## Conformance

Two suites, both pinned in `script/bootstrap`:

- [html5lib-tests](https://github.com/html5lib/html5lib-tests) `tokenizer/*.test`, fetched to `Suites/html5lib-tests`.
- The html5lib tree-construction tests, `html/syntax/parsing/resources/*.dat` in [web-platform-tests](https://github.com/web-platform-tests/wpt), fetched to `Suites/wpt`. html5lib-tests moved them there in June 2026.

How they are run:

- `script/bootstrap` fetches the suites. `script/test` runs them along with the unit tests.
- `Tests/Fixtures/ExpectedFailures/<suite path>/<file>.txt` lists the tests of one upstream file that are expected to fail, one per line. No file means no expected failures.
- The ratchets are `HTML5LibTokenizerTests` and `HTML5LibTreeConstructionTests`. They fail when a test fails that is not listed, and when a listed test passes. The lists only shrink.
- After making tests pass, rewrite the lists with `HTMLPARSER_UPDATE_EXPECTED_FAILURES=1 script/test` and check that the diff only removes lines.
- `HTMLPARSER_SHOW_FAILURES=1 script/test` prints what each failing test produced next to what it expected.
- The tokenizer ratchet writes one result per upstream file to `.build/conformance/` with `ConformanceResult.swift` (a copy of the repo's template), under the name `html5lib tokenizer`. The tree-construction ratchet writes none: `DocumentParser` reports that row.

Tokenizer:

- A line is the test's index in the file, the initial state, and the description.
- A test passes when the tokens and the parse errors (code, line, and column, in order) all match.
- `xmlViolation.test` is not run. It tests the optional coercion of a DOM into an XML infoset, which is not tokenization.
- A test runs once per initial state. `doubleEscaped` tests run through `HTMLTokenizer(utf16:)`, since their escapes can name a lone surrogate. The ones that do not pass are explained under Decisions; how many pass is on [the conformance site's HTML page](https://oncemoreintotheabyss.github.io/browser/spec/html/).

Tree construction:

- A line is the test's index in the file, the scripting flag, and the first line of the input.
- A test runs with scripting off and with scripting on, unless it says `#script-off` or `#script-on`. `#document-fragment` tests run through fragment parsing with the named context element.
- `TreeRecorder` applies the events to a plain tree, `HTML5LibTreeSerializer` writes it in the suite's format, and the test passes when that text equals `#document`. Parse errors are not compared.
- `eventsApplyInEveryContext` parses every input of the suite as a fragment in sixteen different contexts. It has no expected trees; it checks that the parser reaches the end and never breaks the event contract.
- Every file passes in full except `webkit02.dat` (the four `selectedcontent` tests) and the four `scripted_*.dat` files (they need a script to run during parsing). Both are explained under Decisions.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **Only `DocumentParser` reports "html5lib tree construction".** Both packages ran the same suite under one row name, so the report added them together and counted every run twice. `DocumentParser` builds a real DOM, which is what the suite tests, so its numbers are the row; this package keeps its ratchet as a test. Rejected: two rows with different names, which shows one suite twice.
- **Whether a document is an iframe srcdoc document is an initializer argument.** It is a fact about the consumer's document (its URL is `about:srcdoc`), and the "initial" insertion mode reads it to skip the quirks decision. The DOCTYPE's own parse error is still reported, as the specification says. The "parser cannot change the mode" flag is left out: nothing in the HTML standard sets it. Rejected: an options struct for one boolean, and taking the document URL (URL matching is not this package's job).
- **There is no nesting depth limit yet.** The specification allows one and browsers have one (512 in Blink). Without it, twenty thousand nested `<div>` (100 KB) take about 1.2 s in a release build, because every block start tag searches the whole stack for a `p` in button scope. Rejected for now: picking a limit before there is a consumer to agree it with.
- **An open element's category is worked out once.** Whether it is in the special category and whether it bounds a scope are stored when the element is created, and "parsing template contents" is read off the stack of template insertion modes, which is not empty exactly when a template is open or is the context element. Scope searches then cost one comparison per element. For reference, a release build parsed 8.7 MB of ordinary markup into 1.6 million events in 1.1 s (about 8 MB/s) on an Apple Silicon Mac, measured once with a throwaway test; it was 2.0 s before this change. Rejected for now: interning element names as integers, the likely next step for speed.
- **The `scripted_*.dat` tests stay on the expected-failure lists.** Their six tests expect a script to change the document while it is being parsed (`document.write`, moving a table, changing an attribute). Nothing in this package runs scripts. They are run and listed, not excluded, so that they start passing visibly when a consumer can run them.
- **A fragment's root is `HTMLNodeID.document`.** The specification parses a fragment inside an `html` element and redirects insertions into that element to the fragment. The builder gives its root `html` entry the document identifier and never creates it, so every insertion into the root names the consumer's fragment root directly, and there is no `closeElement` or `addAttributes` for it. Rejected: creating the `html` element and telling the consumer to unwrap it.
- **The fragment context is plain data.** `HTMLFragmentContext` carries what the algorithm reads from the context element: namespace, local name, attributes (for the `annotation-xml` integration point check), whether there is a `form` ancestor, and the document mode. The form element pointer only needs to be non-null in a fragment, so the ancestor form is a sentinel identifier that never appears in an event. Rejected: taking an `HTMLNodeID` for the form, which the consumer would have to invent.
- **`runScript` is sent in fragments too.** A fragment parser normally marks scripts as already started so that they never run, but the streaming variants of the algorithm can run them. That is a decision about the consumer's document, so the builder reports every `</script>` and the consumer decides.
- **Foreign names and attributes are adjusted before `createElement`.** The consumer gets `foreignObject`, `viewBox`, and `xlink:href` as a namespaced attribute, never the tokenizer's lowercase forms. The parse errors for an `xmlns` attribute that disagrees with the element's namespace are not reported.
- **The `selectedcontent` tests stay on the expected-failure lists.** Four tests in `webkit02.dat` expect the text of the selected `option` to appear inside `<selectedcontent>`. That copy is made by the DOM when the parser finishes an `option` (its "children parsed" steps), not by tree construction, so it is the consumer's to do on `closeElement`. Rejected: teaching the test recorder to clone, which would make the tests pass without the parser doing anything.
- **The builder answers the specification's DOM questions from its own bookkeeping.** "Does the table have a parent" (foster parenting), "is the node in the tree" (adoption agency), and "is the second element on the stack a `body` with a parent" (`<frameset>`) are answered from the parent recorded on the stack of open elements. That is right unless a script has moved those nodes during parsing. The checks that only a script can make true are left out: an element that already has a parent when it is inserted, a document that already has an element child, a reference child that has moved. If scripts ever run during parsing, the fix is a small protocol the consumer implements, not a DOM dependency.
- **The adoption agency algorithm is the current text, minus the sanitizer.** The early exit when the current node is the subject and is not in the list, the outer limit of eight passes, the inner limit of three, and "act as any other end tag" when there is no formatting element are all as written. The steps that exist for the sanitizer (pending redirects, replace with children) are left out. The bookmark is kept as an index into the list of active formatting elements and adjusted when an earlier entry is removed.
- **A formatting element's token is its entry.** The list of active formatting elements must remember the token each element was created for, for the Noah's Ark comparison and to create the element again. An entry holds the element's name and token attributes, which is that token. Rejected: keeping the tokenizer's token next to each entry.
- **The "in body" start tags are looked up in three functions.** One `switch` over every tag name is too long for the function length lint, so the tags are split by kind (document and blocks, formatting and embedded content, form controls and the rest) and each function's `default` hands on to the next. Rejected: a dictionary from name to closure, which is harder to read against the specification and allocates.
- **Unbuilt insertion modes fell through to "any other tag".** Tree construction landed over three pull requests. While it did, a tag whose handling was not written yet was treated as an ordinary element, which always terminates, and the tests that needed it sat on the expected-failure lists. Rejected: one pull request for all of tree construction (thousands of lines through a merge queue), and an explicit "unimplemented" mode as the tokenizer had (there is no natural place to stop a tree builder).
- **"Reprocess the token" goes straight to the new insertion mode's rules.** It does not go back through the tree construction dispatcher, so it cannot be diverted to the foreign content rules. Every place the specification reprocesses, the current node is an HTML element or the token is the end of the file, so the dispatcher would pick the HTML rules anyway.
- **Tree construction's parse errors share one code and are not compared in conformance.** The specification says only "parse error" for them, so they are reported as `HTMLParseErrorCode.treeConstruction`, located at the end of the token being processed. The one exception has a code in the specification: `non-void-html-element-start-tag-with-trailing-solidus`, located at the start tag. The tree-construction tests list errors as free text whose count is known to differ between implementations, so the ratchet compares trees only. Rejected: inventing a code per error site (dozens of names nobody else uses), and not reporting them at all (a developer tool wants to know that an end tag was ignored).
- **Errors are still drained, not events.** `HTMLTreeBuilder.takeParseErrors()` returns the tokenizer's errors and tree construction's own in the order they were found. Rejected: a `parseError` event as the proposal had, because most consumers ignore errors and would pay for them in the event stream.
- **`createElement` carries the form element pointer, not a form association.** Whether an element is associated with the open form depends on DOM facts (is it form-associated, is it listed with a `form` attribute, is it in the same tree). The builder reports `formOwner` when its own side of the conditions holds and the consumer checks the rest. Rejected: an `associateForm` event, which would need the builder to know which elements are form-associated.
- **No event for `<meta charset>`.** Changing the encoding is between the consumer and the decoder; the consumer sees the `meta` element and its attributes in `createElement`. Rejected: the proposal's `encodingDeclared` event, which would put encoding label parsing in this package.
- **`closeElement` is sent for every element popped off the stack of open elements.** It is where the specification "finishes parsing the children" of an element, which is when a consumer processes a `style` or `title`, and it lets a consumer know an element is complete. Rejected: sending it only for elements with children-parsed steps, which would put a list of such elements in this package.
- **`runScript` is the last event of its `</script>` token.** The builder reads a token only when its event queue is empty, so a consumer that stops pulling at `runScript` has paused the parser exactly where the specification runs the script. Nothing else is needed for the seam; what is missing is a way to feed the tokenizer more input.
- **Text is batched the way the specification's "pending text" is.** Character tokens that go to the same insertion location are collected and sent as one `insertText`. The builder flushes before every other event, so events are always in tree order. The consumer does the final step, appending to a preceding text node.
- **Element positions come from a second cursor over the input.** The tokenizer records the offset of the `<` of the start tag it is building (`startTagOffset`), and the builder turns offsets into lines and columns with its own copy of the input stream, which shares storage with the tokenizer's. Start tags and tree construction errors are located in input order, so the input is walked once. Rejected: a position on every `HTMLToken` (changes the tokenizer's contract and its tests), and using the tokenizer's own cursor (it serves the tokenizer's errors, which are located out of step with tags).
- **Only elements and template contents have node identifiers.** Comments, document types, processing instructions, and text are each one `insert...` event, because the builder never refers to them again. The proposal had a create event and an insert event for every node. Rejected: that, which doubles the events for nothing.
- **The builder's shadow of the tree is the stack of open elements and one parent pointer.** Each entry holds the element's identifier, namespace, local name, token attributes, and the node it was last inserted into. The parent is only read for elements on the stack (foster parenting asks for the table's parent, the adoption agency algorithm asks whether a node is in the tree), so it is only kept up to date there. Rejected: a full shadow tree with child lists, which would be a second DOM.
- **Enum payload labels are at least three characters.** The repo's identifier lint applies to associated value labels, so events read `insert(_:into:)` and `addAttributes(_:element:)` where the proposal had `at:` and `to:`.
- **The tree-construction tests come from web-platform-tests.** html5lib-tests deleted `tree-construction/` in June 2026 (its commit 224991ec, "Tree construction tests have moved to WPT"), so the commit this package pins for the tokenizer tests does not have them. They are fetched from `html/syntax/parsing/resources/` of WPT at the commit the other packages pin. Rejected: pinning a second, older html5lib-tests commit, which would freeze the tests at their last state before the move.
- **The current specification is followed, including where it differs from older parsers.** There is no "in select" insertion mode any more, `select` is a scope boundary, processing instructions are tokens, and the adoption agency algorithm is the current text. The sanitizer, declarative shadow roots, `<template for>` patching, and speculative parsing are woven through the same text and are left out: they need a DOM or a fetcher.
- **Sixteen html5lib tests stay on the expected-failure lists.** All in `test3.test` (`<?a a`, `<?a a?`, and their siblings) look like upstream mistakes: the input is five characters long, the expected `eof-in-processing-instruction` is at column 4 where every other end-of-file error is one past the end, and the `?` variants do not have the `?` in their input. Rejected: special-casing the column to match.
- **A parse error is located at the character the state was looking at.** A state that consumes a character reports at that character, and the end of the input is one column past the last character. A state that finds an error without consuming (markup declaration open, named character reference, numeric character reference end) reports at the next character. The specification does not define locations; this is what html5lib-tests expects.
- **Columns count UTF-16 code units.** A code point outside the Basic Multilingual Plane is two columns wide. Rejected: counting code points, which is more natural in Swift but disagrees with html5lib-tests and with how JavaScript-facing tools count.
- **Input stream errors are reported when a character is first consumed.** They are found in the same pass as tokenization instead of a separate pass over the input, and come out in input order with the tokenizer's own errors. When a state reports an error at the next character without consuming it, that character is checked first.
- **Named character references are generated Swift dictionaries, one file per first letter.** `script/generate-named-character-references` writes them from the specification's `entities.json`. They are merged into one dictionary on first use, and a reference is matched by trying the longest candidate first. Rejected: one 2,231-line file (over the file length lint, and a merge hot spot), a JSON resource (a bundle lookup and a parse at startup), and a trie (more code; worth it only if profiling says so).
- **Unwritten states were one explicit `unimplemented` state.** While the tokenizer was being built up over several PRs, a transition into a group of states that did not exist yet went to `State.unimplemented`, which discarded the rest of the input. Rejected: landing the whole state machine in one PR (too big to review), and treating unwritten markup as text (wrong output that looks plausible). The affected tests sat in the expected-failure lists, and the state was deleted when the last group landed.
- **Parse error codes are the specification's strings, not enum cases.** `HTMLParseErrorCode` wraps a string and is written as a literal: `report("eof-in-tag")` reads like the specification's "this is an eof-in-tag parse error". Rejected: an enum with one case per code, because ten of the specification's names are longer than the repo's 40-character identifier limit, and abbreviating them breaks the no-abbreviations rule. Literals are checked against the full list of codes in debug builds.
- **States are nested enums, one per group.** `State` has one case per group and each group is an enum of its states, as in `.text(.rcdata)`. Rejected: one flat enum of all 84 states with a single `switch`, which the cyclomatic complexity lint (10) does not allow and which would put every state in one file; and a table of closures indexed by state, which is slower to dispatch and easy to get out of order.
- **`xmlViolation.test` is excluded from the conformance run.** Its expected output assumes the "coercing an HTML DOM into an infoset" tweaks, which are optional and belong to whoever builds an XML infoset. Rejected: running it and listing its tests as permanent expected failures.
- **Lone surrogates come in through `HTMLTokenizer(utf16:)`, and leave as U+FFFD** (issue 970). Only a script's string can hold one (decoders replace them), so `document.write()` will hand its UTF-16 to that entry point: each lone surrogate is a `surrogate-in-input-stream` error at its own position and is tokenized as U+FFFD. The standard keeps the surrogate in the token; tokens hold `Unicode.Scalar` and `String`, which cannot, and the DOM's character data cannot either (issue 429). The `String` entry point, which every decoded document uses, is unchanged. Rejected: tokenizing UTF-16 code units or raw `UInt32` code points throughout, which would make every token carry non-`String` text for an input only scripts make; leaving the four html5lib tests listed, when the error is cheap to report.
- **The input is normalized into an array of Unicode scalars up front.** Newline normalization, lookahead, reconsuming, and line and column numbers all become index arithmetic. Rejected for now: tokenizing the string's UTF-8 in place, which uses a quarter of the memory for ASCII and is the likely next step for speed; correct comes first. For reference, a release build tokenized 11.6 MB of ordinary markup in 0.37 s (about 30 MB/s) on an Apple Silicon Mac, measured once with a throwaway test.
- **The whole document is given at once.** `HTMLTokenizer.init` takes the full text. Rejected for now: incremental input (network chunks, `document.write()`), which needs the tokenizer to suspend in the middle of a lookahead. The pull-based `nextToken()` was chosen so that adding an "append more input" call later does not change how tokens are read.
- **Parse errors are collected and drained, not returned with tokens.** `takeParseErrors()` returns the errors found since the last call. Rejected: an error token in the token stream (most consumers ignore errors and would have to filter them), and a callback (a closure in a `Sendable` struct).
- **Parse errors carry line and column.** They are computed only when an error is reported, by walking forward from the previous error's position, so well-formed input pays nothing. html5lib-tests checks them.
- **The tokenizer is pulled, one token per call.** Tree construction has to change tokenizer state between tokens, and with a pull API the tokenizer cannot have run ahead. Rejected: a callback or delegate per token, and returning an array of all tokens.
- **End tags carry only a name.** Attributes and a trailing solidus on an end tag are parse errors and are never used by tree construction. Rejected: one tag payload shared by start and end tags.
- **Character tokens are one code point each.** This is what the specification emits, and tree construction looks at each one (whitespace, U+0000, anything else). Rejected: runs of text as a `String`, which is faster but pushes the splitting onto every consumer; it can be added later as an optimization inside the package.
- **Processing instructions are tokenized.** The current specification tokenizes `<?target data?>` as a processing instruction token (five new states) instead of a bogus comment, and html5lib-tests expects it.
