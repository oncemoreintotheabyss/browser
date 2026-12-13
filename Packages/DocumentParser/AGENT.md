# DocumentParser

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The join between the HTML parser and the DOM (plan components E3 and E4, milestone E-1). It pulls tree-construction events from `HTMLParser`'s `HTMLTreeBuilder` and applies them to a `DOMTree` from the `DOM` package: whole documents, and fragments parsed into an element as setting `innerHTML` does. It also does the work the HTML standard assigns to element creation, insertion, and popping that the tree builder leaves to its consumer: form owner association and the `selectedcontent` copy. (Template contents are the DOM's.) And the way back: the HTML fragment serialization algorithm, which is what `innerHTML` returns.

Not here: decoding bytes, running scripts, `document.write()`, custom elements, form control state (values, checkedness, the reset algorithm), shadow roots, and XML serialization.

Where the rest attaches:

- Bytes in: a loader decodes with the `TextEncoding` package (BOM sniff, the `<meta charset>` prescan, which belongs to that loader, then `Encoding.decode`) and passes the resulting `String` to `parseDocument`. If the encoding has to change mid-parse, the loader starts over with a fresh `DocumentTree` or document. Nothing in this package needs to change for that until input becomes incremental.
- Scripts: a `ScriptElementHandling` passed to `parseDocument(_:isScriptingEnabled:scripts:)` gets each `script` element right after the tree builder's `runScript` event, the last of its `</script>` token, so the parser is paused exactly where the standard says. Preparing, fetching, and running the script are the handler's.

## Contract

Exposed: `DocumentTree`, a `Sendable` struct holding `dom: DOMTree` plus what the DOM package does not model yet (form owners). Its members:

- `init(dom:)`: wrap an existing tree, or start with an empty one.
- `parseDocument(_:isScriptingEnabled:) -> NodeID`: parse a whole document into a new HTML document in `dom` and return it. The scripting flag only changes how `<noscript>` is parsed.
- `parseDocument(_:isScriptingEnabled:scripts:) -> NodeID`: the same, pausing at each `</script>` to call `scripts.runScript(_:startLine:in:)` with the element, its start tag's line, and the tree `inout`; what the handler changes is in the tree when parsing resumes.
- `ScriptElementHandling`: the protocol of that handler.
- `parsePlainTextDocument(_:contentType:) -> NodeID`: parse the decoded text of a text file (`text/plain` and the other types a browser shows as text) into a new HTML document whose body is one `pre` holding the text, through `HTMLTreeBuilder(plainText:)`. The document's content type is `contentType`, the response's MIME type, `text/plain` when not given. The loader decodes it with the plain-text encoding rules.
- `parseFragment(_:into:isScriptingEnabled:)`: parse in the context of the element `into` and replace its children with the result (its template contents, for a `template`).
- `templateContents(of:) -> NodeID?`: a `template` element's contents, a document fragment. It forwards to `dom.templateContents(of:)`.
- `formOwner(of:) -> NodeID?`: the form a form-associated element was associated with while parsing.
- `serializeHTMLFragment(of:isScriptingEnabled:) -> String`: the HTML fragment serialization algorithm, which writes the children of an element, document, or document fragment (a `template`'s contents for a `template`). `serializeHTML(of:isScriptingEnabled:) -> String` writes the node itself too, as `outerHTML` does.
- `html5libFormat(of:) -> String`: the descendants of a node in the html5lib tree-construction tests' format, used by the conformance tests and by the `HeadlessShell` tool.

Consumed: `HTMLTreeBuilder` and its event types from `HTMLParser`; `DOMTree`, `NodeID`, `Namespace`, `Attribute`, and `DocumentMode` from `DOM`.

`DocumentTree` is a value, like `DOMTree`. The DOM package's two usage hazards apply to it unchanged: keep it in one stored property and mutate it there, and do not create nodes inside the arguments of a read.

## Conformance

The html5lib tree-construction tests, `html/syntax/parsing/resources/*.dat` in web-platform-tests, at the commit `HTMLParser` pins (see `script/bootstrap`).

- `HTML5LibTreeConstructionTests.conformance` parses each test into a real `DOMTree`, writes it with `html5libFormat(of:)`, and compares the text with `#document`. Fragment tests parse into a context element of an empty no-quirks HTML document. Parse errors are not compared.
- `Tests/ExpectedFailures/wpt/html/syntax/parsing/resources/<file>.txt` lists a file's expected failures, one per line. No file means none. The run fails on an unlisted failure and on a listed pass.
- The conformance ratchets (this one and `WPTFragmentParsingTests`) are ConformanceRunner's: `CONFORMANCE_RATCHET=tighten script/test` drops the cases that now pass, and `CONFORMANCE_VERBOSE=1` prints each mismatch. The serialization round trip keeps its own lists under `Tests/ExpectedFailures/round-trip/`, which `DOCUMENTPARSER_UPDATE_EXPECTED_FAILURES=1 script/test` rewrites and `DOCUMENTPARSER_SHOW_FAILURES=1` explains: it is this package's own check, not an upstream suite.
- `fragmentsApplyInEveryContext` parses every input of the suite as a fragment in eleven contexts inside a `form` and a `select`. It has no expected trees; a debug build stops if the DOM refuses an insertion.
- The runs that do not pass are those of the four `scripted_*.dat` files, which need a script to run during parsing, the same as in `HTMLParser`. The four `selectedcontent` tests in `webkit02.dat` that `HTMLParser`'s own recorder cannot pass pass here. No test passes in `HTMLParser`'s recorder and fails through the DOM.

Four pages of web-platform-tests' `html/syntax/parsing-html-fragments` test fragment parsing through `innerHTML`: `tokenizer-modes-001.html`, `fragment-parse-form-in-template-001.html` and `-002.html`, and `fragment-parse-form-owner-001.html`. Each is ported subtest by subtest to `Tests/Fixtures/WPT/html/syntax/parsing-html-fragments/<page>.json` (a document to parse, fragments to parse into context elements, and what the page asserts) and run by `WPTFragmentParsingTests`, with expected failures by subtest name under `Tests/ExpectedFailures/wpt/html/syntax/parsing-html-fragments/`. They report to `DocumentLoader`'s row for that folder, "wpt html/syntax/parsing-html-fragments" under "URL and encoding".

Serialization is checked by round trips. `HTMLSerializationRoundTripTests` parses every document input of the same suite, serializes it, parses the result, and compares the two trees. `Tests/ExpectedFailures/round-trip/<file>.txt` lists the inputs that do not survive, with the same ratchet. Every one is a case the standard says does not round-trip: a doctype's public and system identifiers are not serialized (so the mode changes), `plaintext` has no end tag, a leading newline in `pre`, `textarea`, and `listing` is dropped, a carriage return becomes a newline, text that looks like markup in `script` or a comment, and trees the parser builds but would not build from their own markup (nested `a` through a `table`, a `p` around a `table` in quirks mode).

## Benchmark

`script/benchmark` builds and runs the `DocumentParserBenchmark` executable in release mode. It is not part of `script/test`. It parses a document three ways and reports the best of five rounds: the tree builder's events with nothing applying them, the same parse into a `DOMTree`, and serializing the tree back to HTML. With no argument it generates an 8 MB page of ordinary markup (`SyntheticPage`); pass a byte count for another size, or a path to parse a file.

Apple M1, Swift 6.4.2, release build:

| Input                                         |    Size | Events alone | Into `DOMTree` | Serialize |
|-----------------------------------------------|--------:|-------------:|---------------:|----------:|
| generated page                                |  8.0 MB |     9.9 MB/s |       9.7 MB/s | 41.2 MB/s |
| HTML standard, multipage `parsing.html`       | 0.87 MB |    11.7 MB/s |      11.2 MB/s | 40.7 MB/s |
| HTML standard, multipage `form-elements.html` | 0.46 MB |    11.8 MB/s |      11.1 MB/s | 41.0 MB/s |

Applying the events to the DOM costs 2 to 5 percent on top of the tree builder: building is dominated by tokenization and tree construction, not by the DOM. The place to look for parsing speed is `HTMLParser` (its Decisions name tokenizing UTF-8 in place and interning names as the next steps).

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **The `innerHTML` pages are ported as fixtures of steps, not run.** Running them needs JavaScript with the DOM bound, which does not exist. A fixture names the document, the fragments, and the assertions; `document.createElement` is an element made and not inserted. `fragment-parse-form-owner-001.html` writes its first case into an iframe with `document.write`, which is a whole-document parse, and its `DOMParser` case is the same parse again, so both are ported as `parseDocument`. A page's setup markup is cut to what the subtest reads. Rejected: hand-written Swift tests per subtest, which a ratchet cannot count by upstream name.
- **Only this package reports "html5lib tree construction".** `HTMLParser` ran the same suite under the same row name and the report added the two (#967). This package measures it through a real DOM, which is what the suite tests.

### Scripts run through a synchronous handler, called from the parse loop

`parseDocument(_:isScriptingEnabled:scripts:)` calls its `ScriptElementHandling` after the `runScript` event, with the tree `inout`, and only then pulls the next event. The handler is synchronous: the parser is not incremental and cannot wait, so a handler that needs an external script fetches it before the parse (a preload pass over a first parse of the same text is enough) and runs it from memory at the pause. Rejected: an `async` handler, which would make the parse loop `async` with the tree held across suspensions for a gain that only incremental input can use; and keeping `runScript` inside `TreeEventApplier`, which would make the applier generic over the handler. The applier records each `script` element's start tag line, so error messages can point into the document.

- **The conformance report gets the tree-construction ratchet only**, as "html5lib tree construction" under "HTML", one result per `.dat` file. The round-trip ratchet is not reported: its expected failures are mostly inputs the standard says do not round-trip, so its pass rate measures the suite's inputs, not this package's conformance.
- **The benchmark generates its input.** A large real page cannot be committed (fixtures are small) and fetching one makes the numbers depend on the network and on the page changing. The generated page has the shape of real markup, and a file path can be given to measure a real page. Rejected: a test with a time limit, which is flaky in CI.
- **Template contents come from the DOM.** The DOM gives every HTML `template` its contents when the element is created, owned by the document's inert template document as the standard says, and adopts and clones them. The tree builder's `createTemplateContents` event now only names that fragment. This replaced a side table here, whose contents were owned by the template's own document and which a `template` created through the DOM directly only got when a fragment was parsed into it. The parser still creates elements in the document being parsed; inserting them into template contents adopts them into the inert document, which is the node document the standard's "create an element for the token" gives them.
- **Processing instructions go through the DOM's parser entry point**, `createProcessingInstruction(uncheckedTarget:data:in:)`, which checks nothing. It replaced a call to the script-facing method that could refuse the node.
- **HTML serialization lives here, next to parsing.** It needs template contents, and it is the inverse of what this package does. It walks with an explicit stack, not the standard's recursion. Elements that serialize as void and the raw text parents are HTML-namespace checks: the standard's element types are HTML elements. Scripting is a parameter, false by default, because no document has a browsing context yet; a document parsed with scripting on must be serialized with it on to round-trip its `noscript`. Rejected: a separate serializer package (one more package for one file).
- **Serialization is tested by round-tripping the parser's own suite**, with a ratchet of the inputs the standard says do not survive. Rejected: comparing with a browser's `innerHTML` output (nothing in the repo runs one), and hand-written expected strings for the whole suite.
- **The package is named `DocumentParser`.** It collides with nothing in Foundation, SwiftUI, or WebKit (checked against the SDK's headers and Swift interfaces). Rejected: `HTMLDocument` (the DOM interface of that name will want it in the Bindings or Document package), `DOMParser` (a web API a binding will expose), and `HTMLTreeBuilder` (taken by `HTMLParser`).
- **The tree and its side tables travel together as `DocumentTree`.** The DOM package does not model form owners, so they live in a dictionary next to the `DOMTree`, in one value. Rejected: extending `DOMTree` from here (stored state cannot be added in an extension), and two `inout` arguments on every call.
- **Parser identifiers map to nodes through an array.** `HTMLNodeID`s are handed out densely and in increasing order, so the map is an array indexed by the raw value (index 0 is the document or fragment root). Rejected: a dictionary, which hashes on every event.
- **A parser identifier the map does not know traps.** It can only happen if `HTMLTreeBuilder` breaks its contract, which its own tests check. A DOM insertion the parser asked for that the DOM refuses is dropped, as the standard says for a failed insertion, and stops a debug build, because without scripts it means a bug in this package or the tree builder.
- **The fragment parser builds straight into a document fragment.** The current standard redirects insertions into the fragment parser's root `html` element to a `DocumentFragment` of the context element's node document, and the tree builder names that root `HTMLNodeID.document`. So nodes are created in the right document from the start, and no temporary document is made. Then the fragment replaces the context's children (or its template contents), as the `innerHTML` setter's "replace all" does.
- **The fragment context is read from the real element.** Namespace, local name, attributes, whether it or an ancestor is an HTML `form`, and its document's mode. An element in a namespace the parser never creates (none, or an XML one) is described as HTML; that case needs an XML document, which nothing makes yet.
- **Form owners are checked at the first insertion after creation.** The tree builder reports `formOwner` when its side of step 29 of "create an element for the token" holds. Here the element must be an HTML form-associated element (`button`, `fieldset`, `img`, `input`, `object`, `output`, `select`, `textarea`), must not be a listed element with a `form` attribute, and its intended parent must be in the same tree as the form. The intended parent is known only when the `insert` event comes, which is the parent the standard means. Form-associated custom elements do not exist yet.
- **`selectedcontent` is updated from the synchronous steps only.** The standard updates it from the `option` and `select` children parsed steps, the `selectedcontent` insertion and post-connection steps, and microtasks. Without scripts, every microtask update is repeated by a later children parsed step with the same result, so microtasks are not modeled. After a fragment is set into a connected element, each `select` that an inserted `option` or `selectedcontent` belongs to is updated once.
- **An option's selectedness is worked out from attributes when needed.** Without scripts or user input, the selectedness setting algorithm run at each insertion settles on the last option with a `selected` attribute, or else the first enabled option when the display size is 1. It is computed only after a `selectedcontent` has been created in the parse, so ordinary pages pay nothing. Rejected: storing selectedness and dirtiness per option, which is state for the form controls to own when they exist.
- **`option` clones made for a `select multiple` carry no selectedness or source option.** Only the clones' children and attributes matter to the tree; the state is the form controls' to add.
- **`html5libFormat` is public.** Both the conformance tests and the `HeadlessShell` tool print trees in that format, and it is the format other engines' parser tests use. It walks with an explicit stack, so deep markup cannot overflow the call stack.
- **Expected-failure lists are in `Tests/ExpectedFailures/`**, as the root `AGENT.md` says, not `Tests/Fixtures/ExpectedFailures/` as in `HTMLParser`.
