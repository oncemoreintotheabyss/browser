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

## Conformance

The suite is [html5lib-tests](https://github.com/html5lib/html5lib-tests) `tokenizer/*.test`, pinned in `script/bootstrap` and fetched to `Suites/html5lib-tests`.

- `script/bootstrap` fetches the suite. `script/test` runs it along with the unit tests.
- `Tests/Fixtures/ExpectedFailures/html5lib-tests/tokenizer/<file>.txt` lists the tests of one upstream file that are expected to fail, one per line: the test's index in the file, the initial state, and the description. No file means no expected failures.
- The ratchet is `HTML5LibTokenizerTests`. It fails when a test fails that is not listed, and when a listed test passes. The lists only shrink.
- After making tests pass, rewrite the lists with `HTMLPARSER_UPDATE_EXPECTED_FAILURES=1 script/test` and check that the diff only removes lines.
- A test passes when the tokens and the parse errors (code, line, and column, in order) all match.
- `xmlViolation.test` is not run. It tests the optional coercion of a DOM into an XML infoset, which is not tokenization.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **Unwritten states are one explicit `unimplemented` state.** While the tokenizer is being built up over several PRs, a transition into a group of states that does not exist yet goes to `State.unimplemented`, which discards the rest of the input. Rejected: landing the whole state machine in one PR (too big to review), and treating unwritten markup as text (wrong output that looks plausible). The affected tests sit in the expected-failure lists, and the state is deleted when the last group lands.
- **Parse error codes are the specification's strings, not enum cases.** `HTMLParseErrorCode` wraps a string and is written as a literal: `report("eof-in-tag")` reads like the specification's "this is an eof-in-tag parse error". Rejected: an enum with one case per code, because ten of the specification's names are longer than the repo's 40-character identifier limit, and abbreviating them breaks the no-abbreviations rule. Literals are checked against the full list of codes in debug builds.
- **States are nested enums, one per group.** `State` has one case per group and each group is an enum of its states, as in `.text(.rcdata)`. Rejected: one flat enum of all 84 states with a single `switch`, which the cyclomatic complexity lint (10) does not allow and which would put every state in one file; and a table of closures indexed by state, which is slower to dispatch and easy to get out of order.
- **`xmlViolation.test` is excluded from the conformance run.** Its expected output assumes the "coercing an HTML DOM into an infoset" tweaks, which are optional and belong to whoever builds an XML infoset. Rejected: running it and listing its tests as permanent expected failures.
- **Lone surrogates are not supported.** Input is a Swift `String`, which cannot hold one, so `surrogate-in-input-stream` is never reported, and the html5lib tests that feed a lone surrogate stay in the expected-failure lists. Rejected: tokenizing UTF-16 code units or raw `UInt32` code points, which would let `document.write()` pass surrogates through but would make every token carry non-`String` text.
- **The input is normalized into an array of Unicode scalars up front.** Newline normalization, lookahead, reconsuming, and line and column numbers all become index arithmetic. Rejected for now: tokenizing the string's UTF-8 in place, which uses a quarter of the memory for ASCII and is the likely next step for speed; correct comes first.
- **The whole document is given at once.** `HTMLTokenizer.init` takes the full text. Rejected for now: incremental input (network chunks, `document.write()`), which needs the tokenizer to suspend in the middle of a lookahead. The pull-based `nextToken()` was chosen so that adding an "append more input" call later does not change how tokens are read.
- **Parse errors are collected and drained, not returned with tokens.** `takeParseErrors()` returns the errors found since the last call. Rejected: an error token in the token stream (most consumers ignore errors and would have to filter them), and a callback (a closure in a `Sendable` struct).
- **Parse errors carry line and column.** They are computed only when an error is reported, by walking forward from the previous error's position, so well-formed input pays nothing. html5lib-tests checks them.
- **The tokenizer is pulled, one token per call.** Tree construction has to change tokenizer state between tokens, and with a pull API the tokenizer cannot have run ahead. Rejected: a callback or delegate per token, and returning an array of all tokens.
- **End tags carry only a name.** Attributes and a trailing solidus on an end tag are parse errors and are never used by tree construction. Rejected: one tag payload shared by start and end tags.
- **Character tokens are one code point each.** This is what the specification emits, and tree construction looks at each one (whitespace, U+0000, anything else). Rejected: runs of text as a `String`, which is faster but pushes the splitting onto every consumer; it can be added later as an optimization inside the package.
- **Processing instructions are tokenized.** The current specification tokenizes `<?target data?>` as a processing instruction token (five new states) instead of a bogus comment, and html5lib-tests expects it.
