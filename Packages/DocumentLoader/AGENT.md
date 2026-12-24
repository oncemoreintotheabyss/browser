# DocumentLoader

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The first step of plan component E16's loading pipeline, for milestone E-6: bytes in, a parsed HTML document out.
It gets `file`, `about`, and `data` URLs from Fetch's scheme fetch and `http` and `https` URLs through a transport (Fetch by default), takes the MIME type and `charset` from `Content-Type` and runs MIME sniffing for a browsing context (`MIMESniffing`), runs the HTML standard's encoding sniffing algorithm (byte order mark, transport `charset`, the `<meta>` prescan of the first 1024 bytes, "get an XML encoding", a default), decodes with `TextEncoding`, parses with `DocumentParser`, and reparses when a `meta` the parser meets changes a tentative encoding.

A response with an XML MIME type is decoded with XMLSyntax's `XMLDocumentDecoder` and parsed into an XML document with `DocumentParser`'s `parseXMLDocument`.

Not here: the Fetch standard itself (`Fetch`), MIME types and sniffing themselves (`MIMESniffing`), documents that are not HTML, XML, or text (images, media), navigation and session history, incremental (streaming) parsing, and scripts.

## Contract

Exposed, all `Sendable`:

- `DocumentLoader`: `load(_: WebURL, parent:) async throws(LoadingError) -> LoadedDocument` for `file`, `http`, and `https` URLs; `document(from: TransportResponse, isLocal:, parent:) throws(LoadingError) -> LoadedDocument` for bytes that have already arrived (standard input, say); `response(for:)` to get a URL's bytes without parsing them; `decode(_:isLocal:)` to decode an HTML response without parsing it, for markup parsed some other way (a fragment).
  Configured with a transport, a default encoding (windows-1252), and the parser's scripting flag.
- `LoadedDocument`: the `DocumentTree`, the document's `NodeID`, its `url` (the final one, after redirects), `mimeType`, `encoding`, and `confidence`.
  The document node carries the same URL and encoding name (`url(of:)`, `encodingName(of:)`), the encoding after any reparse, and its URL's origin (`origin(of:)`): a tuple origin, or a new opaque one for an opaque origin (`file`, `data`, `about`).
  An inherited origin (`about:blank` in a frame, `srcdoc`) is navigation's to set.
  `xmlError` is, for an XML document, the `XMLSyntaxError` that stopped decoding or parsing it; the document keeps what was built before it (nothing, when the bytes did not decode), and showing the error is the caller's.
- XML documents: a response whose computed MIME type is an XML MIME type (`text/xml`, `application/xml`, or a `+xml` subtype) loads as an XML document whose content type is that essence.
  Its encoding is the byte order mark's, then the `Content-Type` `charset`, then the XML declaration's, then UTF-8, with confidence `certain`.
- `LoadingError`: `unreadableFile`, `unsupportedMIMEType` (anything but HTML, XML, and, when asked for, text), `unsupportedScheme`, `transportFailed`, each with a `message`.
- `HTTPTransport`: the protocol a transport conforms to, one `fetch(_: WebURL) async throws -> TransportResponse` that follows redirects.
  `FetchTransport` (the default) runs the Fetch package's fetch of a navigation request and throws Fetch's `NetworkError`, whose `kind` a caller can show; `URLSessionTransport`, the one it replaced, is kept for source compatibility.
  `TransportResponse` is the final URL, the `Content-Type` header value, the body, `isNoSniff`, and `contentDisposition`.
  `fetchStreaming(_:)` returns a `TransportStream` instead, with the body as chunks.
- `EncodingSniffer`, `SniffedEncoding`, `Confidence`: the encoding sniffing algorithm on its own, for callers that decode without parsing a document (a fragment, say).
  `parentEncoding` is what step 6 returns.
- `ParentDocument`: a frame's container document, its `encoding` and `origin` (`init(_: LoadedDocument)` takes them from a loaded one), passed as `parent:`.
  `encoding(inheritedBy:)` is step 6 of encoding sniffing: the parent's encoding for a same-origin child, unless it is UTF-16.
- `MIMEType`: an alias of `MIMESniffing.MIMEType`, which used to live here, so `DocumentLoader.MIMEType` still names it.
- Text documents: with `loadsTextDocuments: true`, `load` and `document(from:isLocal:)` turn a text file (`text/plain`, `text/css`, JavaScript, JSON, `text/vtt`) into a document whose body is one `pre` element holding its text, and whose `head` has a `style` element that wraps long lines (`textDocumentStyleSheet`), instead of `unsupportedMIMEType`.
  Off by default.

Consumed: `DocumentTree` from `DocumentParser`; `HTMLTokenizer` from `HTMLParser`; isomorphic decode, ASCII whitespace, and ASCII lowercase from `Infra`; `DOMTree` reads and `NodeID` from `DOM`; `MIMEType`, `ResourceMetadata`, and `MIMETypeSniffer` from `MIMESniffing`; `Encoding` from `TextEncoding`; `WebURL` from `WebURL`; `Fetcher`, `Request`, `Response`, `NetworkError`, and `HTTPNetwork` from `Fetch`; `XMLDocumentDecoder` from XMLSyntax's `XMLDecoding` product and `XMLSyntaxError` from `XMLSyntax`.
Foundation (`URLSession`, for `URLSessionTransport` only) from the system.

## Conformance

Run `script/bootstrap` once, then `script/test`.
Each conformance test prints `CONFORMANCE <upstream file>: <passing>/<total> passing`.
How many pass is on [the conformance site's Encoding page](https://oncemoreintotheabyss.github.io/browser/spec/encoding/), and for fragment parsing its [HTML page](https://oncemoreintotheabyss.github.io/browser/spec/html/).

- html5lib-tests `encoding/tests1.dat`, `tests2.dat`, `test-yahoo-jp.dat`, at the commit `HTMLParser` pins: each document is loaded from its bytes with no `Content-Type` and the windows-1252 default, and the encoding it ends up with is compared.
  `encoding/scripted/tests1.dat` needs `document.write()` and is not run.
- web-platform-tests MIME type data moved to `MIMESniffing` with the parser.
- web-platform-tests pages, at the commit `DocumentParser` pins, loaded from `Suites/wpt` as the test server sends them: with the `Content-Type` of a `.headers` file beside the page, or as `text/html` with no `charset`.
- The `html/syntax/charset/*.html` reftests (the pages with a `<link rel>`): the page is loaded and its paragraph starting `Test:` must read `ж` exactly when its reference is a `match`.
- `html/syntax/charset/with-inheritance.html` and `without-inheritance.html`: each reftest in an `iframe` is loaded with the page as its `parent`, and its encoding and the character after "Test: " are checked as upstream does.
- `html/syntax/xmldecl/xmldecl-1.html` and `xmldecl-2.html`: the pages are parsed for their `div` classes (the expected encoding) and `iframe` sources (the pages to load).
  `xmldecl-3.html` frames `support/trickle.py`, which sends an XML declaration a byte at a time: its bytes are copied to `Tests/Fixtures/Responses/xmldecl-trickle.htm`, and `FixtureNetwork` sends them the same way (the `Trickle` line of the `.headers` file).
- Pages that report through JavaScript, ported by hand to `Tests/Fixtures/WPT/`, one JSON file per upstream file at its path plus `.json`.
  Each case names the upstream test, the page it loads (the test itself or its frame's resource), and the expected encoding and an element's text or attribute.
  Ported: `encoding/bom-handling.html`, `remove-only-one-bom.html`, `sniffing.html`, `utf-32.html`, `utf-32-from-win1252.html` (the HTML resources; the XML ones need an XML loader), `html/syntax/charset/meta-*.html` and `inheritance-bogus-meta*.html`, and `html/syntax/parsing-html-fragments/the-input-byte-stream-*.html`.
  A response a server script (`.py`) makes is ported to `Tests/Fixtures/WPT/` at the script's path, with a `.headers` file.
- `mimesniff/mime-types/charset-parameter.window.js`, read as data: each `text/html` input of `resources/mime-types.json` it makes a test of is the `Content-Type` of `mime-charset.py`'s body (`<meta charset=utf-8>`, copied to `Tests/Fixtures/WPT/`), and the document's encoding must be the case's, or UTF-8.
  Reported under MIMESniffing's row, "wpt mimesniff".
- Not run: `html/syntax/charset/xhr.html` (`XMLHttpRequest`, issue 977), reported as not run, and `encoding/` tests that need `XMLHttpRequest`, forms, or encoders.

The ratchet is ConformanceRunner's: `Tests/ExpectedFailures/` mirrors upstream paths, one text file per upstream file, one failing case per line.
A missing file means none.
The run fails on an unlisted failure and on a listed case that passes.
`CONFORMANCE_RATCHET=tighten script/test` drops the cases that now pass; ConformanceRunner's `AGENT.md` has the other switches.
A web-platform-tests file ported by hand runs over its upstream subtests, found by name with `WPTSubtestCases`, the ones not ported skipped; where `WPTSubtests` finds no named subtest (a reftest, a page that registers its tests once its frames load, or one test named by the page's title, which it does not read), the ported cases are the file's tests.
A reftest's one case is named by its path.
Subtests are counted from scripts read only from the folders `script/bootstrap` fetches (`WPTConformance.fetchedFolders`); a file whose helper lies outside them counts as a lower bound.
The ratchets are in the `DocumentLoaderConformanceTests` target, apart from the unit tests in `DocumentLoaderTests`, so that `swift test --filter DocumentLoaderTests` builds and runs no ratchet.
What both use (`FixtureNetwork`, `HeadersFile`, `HTML5LibEncodingCase`) is in `DocumentLoaderTestSupport`, a target that is not a product.

The expected failures, and why:

- `html/syntax/charset/in-script.html`, `in-style.html`, `in-title.html`, and the same three frames of `with-inheritance.html` and `without-inheritance.html`: the prescan does not know about raw text elements, so it finds the `meta` inside them, as the standard says.
  The folder's README says these tests follow what WebKit and Blink have in common with whatwg/html#6962, not the standard.

## Seams

- **Changing the encoding while parsing** needs an incremental parser.
  Until then the whole document is parsed once, and if the parser made a `meta` that changes a tentative encoding, it is parsed again (`HTMLDocumentParse`).
  When `HTMLTreeBuilder` takes input in chunks, the change belongs at the `meta` start tag, with step 5's on-the-fly switch when the bytes so far decode the same.
- **Fetch's response in place of `TransportResponse`**: the loader still speaks `HTTPTransport` and `TransportResponse` so callers compile unchanged.
  A navigation algorithm should take Fetch's `Response` (headers, status, the URL list, a streaming body) directly; then `HTTPTransport` can be deprecated, and `URLSessionTransport` removed once nobody names it.
- **Navigation's referrer, origin, and policy container**: `FetchTransport` sends `Request.navigation(to:)` (no referrer, an opaque origin).
  HTML's navigate algorithm supplies them when it exists.
- **Documents that are not HTML**: images are `unsupportedMIMEType`, and so is text unless `loadsTextDocuments` is on.
  HTML's loader for media documents goes here.
- **XML documents** are parsed whole, after all their bytes have come; no scripts run in them, and nothing shows an `xmlError` in the page yet.
- **Steps 2 and 7 of encoding sniffing** (a user's override, a remembered encoding) need a browsing context.
  Step 6 takes the parent as `parent:`; nothing passes one until the engine loads frames.
- **The document's content type** is the DOM's `text/html` default for an HTML document and the essence of the computed MIME type for a text or XML document; a loader for other types sets it when the document is created.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
