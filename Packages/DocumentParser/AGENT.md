# DocumentParser

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The join between the HTML parser and the DOM (plan components E3 and E4, milestone E-1). It pulls tree-construction events from `HTMLParser`'s `HTMLTreeBuilder` and applies them to a `DOMTree` from the `DOM` package: whole documents, and fragments parsed into an element as setting `innerHTML` does. It also does the work the HTML standard assigns to element creation, insertion, and popping that the tree builder leaves to its consumer: template contents, form owner association, and the `selectedcontent` copy.

Not here: decoding bytes, running scripts, `document.write()`, custom elements, form control state (values, checkedness, the reset algorithm), and serializing back to HTML.

Where the rest attaches:

- Bytes in: a loader decodes with the `TextEncoding` package (BOM sniff, the `<meta charset>` prescan, which belongs to that loader, then `Encoding.decode`) and passes the resulting `String` to `parseDocument`. If the encoding has to change mid-parse, the loader starts over with a fresh `DocumentTree` or document. Nothing in this package needs to change for that until input becomes incremental.
- Scripts: `TreeEventApplier.runScript(_:)` is the seam. The tree builder's `runScript` event is the last of its `</script>` token, so a consumer that prepares and runs the script there has paused the parser exactly where the standard says. It does nothing today.

## Contract

Exposed, all `Sendable`:

- `DocumentTree`: a struct holding `dom: DOMTree` plus what the DOM package does not model yet.
  - `init(dom:)`: wrap an existing tree, or start with an empty one.
  - `parseDocument(_:isScriptingEnabled:) -> NodeID`: parse a whole document into a new HTML document in `dom` and return it. The scripting flag only changes how `<noscript>` is parsed.
  - `parseFragment(_:into:isScriptingEnabled:)`: parse in the context of the element `into` and replace its children with the result (its template contents, for a `template`).
  - `templateContents(of:) -> NodeID?`: a `template` element's contents, a document fragment.
  - `formOwner(of:) -> NodeID?`: the form a form-associated element was associated with while parsing.
  - `html5libFormat(of:) -> String`: the descendants of a node in the html5lib tree-construction tests' format, used by the conformance tests and by the `HeadlessShell` tool.

Consumed: `HTMLTreeBuilder` and its event types from `HTMLParser`; `DOMTree`, `NodeID`, `Namespace`, `Attribute`, and `DocumentMode` from `DOM`.

`DocumentTree` is a value, like `DOMTree`. The DOM package's two usage hazards apply to it unchanged: keep it in one stored property and mutate it there, and do not create nodes inside the arguments of a read.

## Conformance

The html5lib tree-construction tests, `html/syntax/parsing/resources/*.dat` in web-platform-tests, at the commit `HTMLParser` pins (see `script/bootstrap`).

- `HTML5LibTreeConstructionTests.conformance` parses each test into a real `DOMTree`, writes it with `html5libFormat(of:)`, and compares the text with `#document`. Fragment tests parse into a context element of an empty no-quirks HTML document. Parse errors are not compared.
- `Tests/ExpectedFailures/wpt/html/syntax/parsing/resources/<file>.txt` lists a file's expected failures, one per line. No file means none. The run fails on an unlisted failure and on a listed pass.
- `DOCUMENTPARSER_UPDATE_EXPECTED_FAILURES=1 script/test` rewrites the lists; check that the diff only removes lines. `DOCUMENTPARSER_SHOW_FAILURES=1 script/test` prints each mismatch.
- `fragmentsApplyInEveryContext` parses every input of the suite as a fragment in eleven contexts inside a `form` and a `select`. It has no expected trees; a debug build stops if the DOM refuses an insertion.
- Status: 3,898 of 3,904 runs pass. The six that do not are the four `scripted_*.dat` files, which need a script to run during parsing, the same as in `HTMLParser`. The four `selectedcontent` tests in `webkit02.dat` that `HTMLParser`'s own recorder cannot pass pass here. No test passes in `HTMLParser`'s recorder and fails through the DOM.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **The package is named `DocumentParser`.** It collides with nothing in Foundation, SwiftUI, or WebKit (checked against the SDK's headers and Swift interfaces). Rejected: `HTMLDocument` (the DOM interface of that name will want it in the Bindings or Document package), `DOMParser` (a web API a binding will expose), and `HTMLTreeBuilder` (taken by `HTMLParser`).
- **The tree and its side tables travel together as `DocumentTree`.** The DOM package does not model template contents or form owners, so they live in dictionaries next to the `DOMTree`, in one value. Rejected: extending `DOMTree` from here (stored state cannot be added in an extension), and two `inout` arguments on every call.
- **Template contents are side-table document fragments owned by the template's own document.** The standard's "appropriate template contents owner document" is an inert document, created once per document that has a browsing context. A parsed document has none here, so it is its own owner. A `template` created through the DOM directly gets its contents the first time a fragment is parsed into it. When the DOM models template contents, the side table goes away.
- **Parser identifiers map to nodes through an array.** `HTMLNodeID`s are handed out densely and in increasing order, so the map is an array indexed by the raw value (index 0 is the document or fragment root). Rejected: a dictionary, which hashes on every event.
- **A parser identifier the map does not know traps.** It can only happen if `HTMLTreeBuilder` breaks its contract, which its own tests check. A DOM insertion the parser asked for that the DOM refuses is dropped, as the standard says for a failed insertion, and stops a debug build, because without scripts it means a bug in this package or the tree builder.
- **The fragment parser builds straight into a document fragment.** The current standard redirects insertions into the fragment parser's root `html` element to a `DocumentFragment` of the context element's node document, and the tree builder names that root `HTMLNodeID.document`. So nodes are created in the right document from the start, and no temporary document is made. Then the fragment replaces the context's children (or its template contents), as the `innerHTML` setter's "replace all" does.
- **The fragment context is read from the real element.** Namespace, local name, attributes, whether it or an ancestor is an HTML `form`, and its document's mode. An element in a namespace the parser never creates (none, or an XML one) is described as HTML; that case needs an XML document, which nothing makes yet.
- **Form owners are checked at the first insertion after creation.** The tree builder reports `formOwner` when its side of step 29 of "create an element for the token" holds. Here the element must be an HTML form-associated element (`button`, `fieldset`, `img`, `input`, `object`, `output`, `select`, `textarea`), must not be a listed element with a `form` attribute, and its intended parent must be in the same tree as the form. The intended parent is known only when the `insert` event comes, which is the parent the standard means. Form-associated custom elements do not exist yet.
- **`selectedcontent` is updated from the synchronous steps only.** The standard updates it from the `option` and `select` children parsed steps, the `selectedcontent` insertion and post-connection steps, and microtasks. Without scripts, every microtask update is repeated by a later children parsed step with the same result, so microtasks are not modeled. After a fragment is set into a connected element, each `select` that an inserted `option` or `selectedcontent` belongs to is updated once.
- **An option's selectedness is worked out from attributes when needed.** Without scripts or user input, the selectedness setting algorithm run at each insertion settles on the last option with a `selected` attribute, or else the first enabled option when the display size is 1. It is computed only after a `selectedcontent` has been created in the parse, so ordinary pages pay nothing. Rejected: storing selectedness and dirtiness per option, which is state for the form controls to own when they exist.
- **`option` clones made for a `select multiple` carry no selectedness or source option.** Only the clones' children and attributes matter to the tree; the state is the form controls' to add.
- **`html5libFormat` is public.** Both the conformance tests and the `HeadlessShell` tool print trees in that format, and it is the format other engines' parser tests use. It walks with an explicit stack, so deep markup cannot overflow the call stack.
- **Processing instructions go through the DOM's script-facing creation method.** The DOM has no non-throwing parser entry point for them. The tokenizer's targets and data already pass its checks; one it refused would stop a debug build.
- **Expected-failure lists are in `Tests/ExpectedFailures/`**, as the root `AGENT.md` says, not `Tests/Fixtures/ExpectedFailures/` as in `HTMLParser`.
