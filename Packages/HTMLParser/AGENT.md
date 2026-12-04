# HTMLParser

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The WHATWG HTML parser, [section 13.2 of the HTML standard](https://html.spec.whatwg.org/multipage/parsing.html). Today that is the tokenizer: it turns already-decoded text into tokens and parse errors. Tree construction comes next and will emit tree-construction events, not DOM nodes, so this package does not depend on the DOM package. Decoding bytes into text (encoding sniffing, `<meta charset>` prescan) is another package's job.

## Contract

Exposed to other packages. All are `Sendable` value types.

- `HTMLTokenizer`: created from a `String` holding the whole document. `nextToken()` returns one `HTMLToken` per call and `nil` after the end-of-file token. `takeParseErrors()` drains the errors found so far.
- The hooks tree construction needs: `switchState(to:)` with an `HTMLTokenizerState` (data, RCDATA, RAWTEXT, script data, PLAINTEXT, CDATA section), `lastStartTagName` (the appropriate end tag check), and `isCDATASectionAllowed` (whether `<![CDATA[` opens a CDATA section).
- `HTMLToken`: `character`, `comment`, `doctype`, `endOfFile`, `endTag`, `processingInstruction`, `startTag`.
- `HTMLAttribute`, `HTMLDoctype`: the data carried by start tag and DOCTYPE tokens.
- `HTMLParseError`: an `HTMLParseErrorCode` (the specification's code, as a string) with a one-based line and column.

Consumed from other packages: nothing.

## Layout

- One file per group of related tokenizer states: `HTMLTokenizer+Text.swift`, and so on. Each state is one function named after the specification's state, with a link to it.
- `HTMLTokenizer+State.swift` lists the groups and dispatches to them.
- `InputStream.swift` is the preprocessed input: newline normalization, lookahead, and line and column numbers.
- `NamedCharacterReferences/` holds the named character reference table, one generated file per first letter. Regenerate it with `rv run script/generate-named-character-references`; do not edit the files.

## Conformance

The suite is [html5lib-tests](https://github.com/html5lib/html5lib-tests) `tokenizer/*.test`, pinned in `script/bootstrap` and fetched to `Suites/html5lib-tests`.

- `script/bootstrap` fetches the suite. `script/test` runs it along with the unit tests.
- `Tests/Fixtures/ExpectedFailures/html5lib-tests/tokenizer/<file>.txt` lists the tests of one upstream file that are expected to fail, one per line: the test's index in the file, the initial state, and the description. No file means no expected failures.
- The ratchet is `HTML5LibTokenizerTests`. It fails when a test fails that is not listed, and when a listed test passes. The lists only shrink.
- After making tests pass, rewrite the lists with `HTMLPARSER_UPDATE_EXPECTED_FAILURES=1 script/test` and check that the diff only removes lines.
- A test passes when the tokens and the parse errors (code, line, and column, in order) all match.
- `xmlViolation.test` is not run. It tests the optional coercion of a DOM into an XML infoset, which is not tokenization.
- `HTMLPARSER_SHOW_FAILURES=1 script/test` prints what each failing test produced next to what it expected.
- Status: 7,026 of 7,046 runs pass (a test runs once per initial state). The 20 that do not are explained under Decisions.

## Proposal: tree-construction events

Not built yet. This is the proposed shape for the next task, so that the DOM package and this one can agree on it before either side depends on it.

### The idea

`HTMLTreeBuilder` runs the tree construction stage (section 13.2.6) over the tokenizer's tokens. It keeps its own stack of open elements, list of active formatting elements, and insertion modes, holding only what the algorithm reads: a node ID, a namespace, a local name, and attributes. It never touches a DOM. Whatever the specification says to do to the document comes out as an `HTMLTreeEvent`, and a consumer (the DOM package, a test serializer, a Markdown renderer) applies the events to whatever tree it has.

### Types

```swift
/// Names a node the builder has asked to be created. The builder allocates them in order;
/// `HTMLNodeID.document` is the document (or the fragment's root).
public struct HTMLNodeID: Hashable, Sendable { public var rawValue: Int }

public enum HTMLNamespace: Sendable { case html, mathML, svg }

/// An attribute after the foreign-content adjustments: `xlink:href` has a namespace and prefix.
public struct HTMLTreeAttribute: Equatable, Sendable {
  public var namespace: HTMLAttributeNamespace?  // xlink, xml, xmlns
  public var prefix: String?
  public var localName: String
  public var value: String
}

/// Where a node goes: the last child of `parent`, or just before `sibling` (foster parenting).
public enum HTMLInsertionPoint: Equatable, Sendable {
  case lastChild(of: HTMLNodeID)
  case before(HTMLNodeID, in: HTMLNodeID)
}

public enum HTMLTreeEvent: Equatable, Sendable {
  // Creating nodes. A created node is not in the tree until it is inserted.
  case createComment(HTMLNodeID, data: String)
  case createDocumentType(HTMLNodeID, name: String, publicIdentifier: String, systemIdentifier: String)
  case createElement(HTMLNodeID, namespace: HTMLNamespace, localName: String, attributes: [HTMLTreeAttribute])
  case createProcessingInstruction(HTMLNodeID, target: String, data: String)

  // Changing the tree.
  case insert(HTMLNodeID, at: HTMLInsertionPoint)
  case insertText(String, at: HTMLInsertionPoint)       // merges with an adjacent text node
  case remove(HTMLNodeID)                                // detach from its parent
  case moveChildren(from: HTMLNodeID, to: HTMLNodeID)    // adoption agency
  case addMissingAttributes([HTMLTreeAttribute], to: HTMLNodeID)  // a second <html> or <body>

  // Facts about nodes that are not tree shape.
  case associateForm(element: HTMLNodeID, form: HTMLNodeID)
  case setTemplateContents(of: HTMLNodeID, to: HTMLNodeID)  // the template's DocumentFragment
  case setDocumentMode(HTMLDocumentMode)                    // noQuirks, limitedQuirks, quirks
  case encodingDeclared(String)                             // <meta charset>, for the decoder

  // Lifecycle.
  case elementClosed(HTMLNodeID)   // popped off the stack of open elements
  case scriptReady(HTMLNodeID)     // </script>: the consumer runs it before pulling again
  case parseError(HTMLParseError)
  case finished
}
```

### Driving it

Pull-based, like the tokenizer: `mutating func nextEvent() -> HTMLTreeEvent?`. The builder owns the tokenizer, switches its state after `<script>`, `<style>`, `<title>`, and so on, and keeps `isCDATASectionAllowed` equal to "the adjusted current node is not in the HTML namespace". Because nothing runs ahead, a consumer that stops pulling at `scriptReady` has paused the parser, which is what `document.write()` and blocking scripts need.

Configuration goes in at `init`: the scripting flag (it changes how `<noscript>` is parsed), and for fragment parsing the context element's namespace, local name, and attributes, whether a form element is an ancestor, and the document mode.

### Text

`insertText` carries a run of text, not one code point. The builder batches consecutive character tokens that go to the same place and flushes before any other event. The consumer does the merge the specification asks for: if the node before the insertion point is a text node, append to it.

### What the builder does not ask the consumer

Nothing, in the first version. The specification reads the DOM in a few places (does the table have a parent, for foster parenting; is the `<html>` element still the first on the stack). The builder answers from its own bookkeeping, which is right unless a script has moved those nodes during parsing. If that case is ever needed, the fix is a small protocol the consumer implements (`hasParent(_:)`), not a DOM dependency.

### How it would be tested

html5lib-tests `tree-construction/*.dat`. The test target gets a small recorder that applies events to a plain in-memory tree and serializes it in the suite's `#document` format, with the same per-file expected-failure ratchet as the tokenizer. The recorder also serves as the hand-written reference consumer for the DOM package to copy from.

### Needed from the tokenizer first

- Incremental input: an "append more text" call and an explicit "no more input", so that `document.write()` and network chunks work. Today the whole document is given at once.
- Possibly runs of text as one token, if profiling shows the per-code-point tokens matter.

### Open questions for the owner

- Should `createElement` carry the source position of the start tag, for developer tools?
- Should events be batched (`nextEvents() -> [HTMLTreeEvent]`) to cut per-event overhead across the package boundary? Easy to add later without changing the event type.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **Twenty html5lib tests stay on the expected-failure lists.** Four in `unicodeCharsProblematic.test` feed a lone surrogate (see below). Sixteen in `test3.test` (`<?a a`, `<?a a?`, and their siblings) look like upstream mistakes: the input is five characters long, the expected `eof-in-processing-instruction` is at column 4 where every other end-of-file error is one past the end, and the `?` variants do not have the `?` in their input. Rejected: special-casing the column to match.
- **A parse error is located at the character the state was looking at.** A state that consumes a character reports at that character, and the end of the input is one column past the last character. A state that finds an error without consuming (markup declaration open, named character reference, numeric character reference end) reports at the next character. The specification does not define locations; this is what html5lib-tests expects.
- **Columns count UTF-16 code units.** A code point outside the Basic Multilingual Plane is two columns wide. Rejected: counting code points, which is more natural in Swift but disagrees with html5lib-tests and with how JavaScript-facing tools count.
- **Input stream errors are reported when a character is first consumed.** They are found in the same pass as tokenization instead of a separate pass over the input, and come out in input order with the tokenizer's own errors. When a state reports an error at the next character without consuming it, that character is checked first.
- **Named character references are generated Swift dictionaries, one file per first letter.** `script/generate-named-character-references` writes them from the specification's `entities.json`. They are merged into one dictionary on first use, and a reference is matched by trying the longest candidate first. Rejected: one 2,231-line file (over the file length lint, and a merge hot spot), a JSON resource (a bundle lookup and a parse at startup), and a trie (more code; worth it only if profiling says so).
- **Unwritten states were one explicit `unimplemented` state.** While the tokenizer was being built up over several PRs, a transition into a group of states that did not exist yet went to `State.unimplemented`, which discarded the rest of the input. Rejected: landing the whole state machine in one PR (too big to review), and treating unwritten markup as text (wrong output that looks plausible). The affected tests sat in the expected-failure lists, and the state was deleted when the last group landed.
- **Parse error codes are the specification's strings, not enum cases.** `HTMLParseErrorCode` wraps a string and is written as a literal: `report("eof-in-tag")` reads like the specification's "this is an eof-in-tag parse error". Rejected: an enum with one case per code, because ten of the specification's names are longer than the repo's 40-character identifier limit, and abbreviating them breaks the no-abbreviations rule. Literals are checked against the full list of codes in debug builds.
- **States are nested enums, one per group.** `State` has one case per group and each group is an enum of its states, as in `.text(.rcdata)`. Rejected: one flat enum of all 84 states with a single `switch`, which the cyclomatic complexity lint (10) does not allow and which would put every state in one file; and a table of closures indexed by state, which is slower to dispatch and easy to get out of order.
- **`xmlViolation.test` is excluded from the conformance run.** Its expected output assumes the "coercing an HTML DOM into an infoset" tweaks, which are optional and belong to whoever builds an XML infoset. Rejected: running it and listing its tests as permanent expected failures.
- **Lone surrogates are not supported.** Input is a Swift `String`, which cannot hold one, so `surrogate-in-input-stream` is never reported, and the html5lib tests that feed a lone surrogate stay in the expected-failure lists. Rejected: tokenizing UTF-16 code units or raw `UInt32` code points, which would let `document.write()` pass surrogates through but would make every token carry non-`String` text.
- **The input is normalized into an array of Unicode scalars up front.** Newline normalization, lookahead, reconsuming, and line and column numbers all become index arithmetic. Rejected for now: tokenizing the string's UTF-8 in place, which uses a quarter of the memory for ASCII and is the likely next step for speed; correct comes first. For reference, a release build tokenized 11.6 MB of ordinary markup in 0.37 s (about 30 MB/s) on an Apple Silicon Mac, measured once with a throwaway test.
- **The whole document is given at once.** `HTMLTokenizer.init` takes the full text. Rejected for now: incremental input (network chunks, `document.write()`), which needs the tokenizer to suspend in the middle of a lookahead. The pull-based `nextToken()` was chosen so that adding an "append more input" call later does not change how tokens are read.
- **Parse errors are collected and drained, not returned with tokens.** `takeParseErrors()` returns the errors found since the last call. Rejected: an error token in the token stream (most consumers ignore errors and would have to filter them), and a callback (a closure in a `Sendable` struct).
- **Parse errors carry line and column.** They are computed only when an error is reported, by walking forward from the previous error's position, so well-formed input pays nothing. html5lib-tests checks them.
- **The tokenizer is pulled, one token per call.** Tree construction has to change tokenizer state between tokens, and with a pull API the tokenizer cannot have run ahead. Rejected: a callback or delegate per token, and returning an array of all tokens.
- **End tags carry only a name.** Attributes and a trailing solidus on an end tag are parse errors and are never used by tree construction. Rejected: one tag payload shared by start and end tags.
- **Character tokens are one code point each.** This is what the specification emits, and tree construction looks at each one (whitespace, U+0000, anything else). Rejected: runs of text as a `String`, which is faster but pushes the splitting onto every consumer; it can be added later as an optimization inside the package.
- **Processing instructions are tokenized.** The current specification tokenizes `<?target data?>` as a processing instruction token (five new states) instead of a bogus comment, and html5lib-tests expects it.
