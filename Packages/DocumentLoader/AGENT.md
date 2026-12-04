# DocumentLoader

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The first step of plan component E16's loading pipeline, for milestone E-6: bytes in, a parsed HTML document out. It reads `file` URLs from disk and fetches `http` and `https` URLs through a small transport, takes the MIME type and `charset` from `Content-Type` and runs MIME sniffing for a browsing context (`MIMESniffing`), runs the HTML standard's encoding sniffing algorithm (byte order mark, transport `charset`, the `<meta>` prescan of the first 1024 bytes, "get an XML encoding", a default), decodes with `TextEncoding`, parses with `DocumentParser`, and reparses when a `meta` the parser meets changes a tentative encoding.

Not here: the Fetch standard (CORS, referrer policy, cookies, the HTTP cache, request bodies), MIME types and sniffing themselves (`MIMESniffing`), documents that are not HTML (XML, plain text, images), navigation and session history, incremental (streaming) parsing, scripts, and setting the document's URL, encoding, and content type on the DOM's document node, which has no fields for them yet.

## Contract

Exposed, all `Sendable`:

- `DocumentLoader`: `load(_: WebURL) async throws(LoadingError) -> LoadedDocument` for `file`, `http`, and `https` URLs; `document(from: TransportResponse, isLocal:) throws(LoadingError) -> LoadedDocument` for bytes that have already arrived (standard input, say); `response(for:)` to get a URL's bytes without parsing them; `decode(_:isLocal:)` to decode an HTML response without parsing it, for markup parsed some other way (a fragment). Configured with a transport, a default encoding (windows-1252), and the parser's scripting flag.
- `LoadedDocument`: the `DocumentTree`, the document's `NodeID`, its `url` (the final one, after redirects), `mimeType`, `encoding`, and `confidence`.
- `LoadingError`: `unreadableFile`, `unsupportedMIMEType` (anything but `text/html`), `unsupportedScheme`, `transportFailed`, each with a `message`.
- `HTTPTransport`: the protocol a transport conforms to, one `fetch(_: WebURL) async throws -> TransportResponse` that follows redirects. `URLSessionTransport` is the real one. `TransportResponse` is the final URL, the `Content-Type` header value, and the body.
- `EncodingSniffer`, `SniffedEncoding`, `Confidence`: the encoding sniffing algorithm on its own, for callers that decode without parsing a document (a fragment, say).
- `MIMEType`: an alias of `MIMESniffing.MIMEType`, which used to live here, so `DocumentLoader.MIMEType` still names it.

Consumed: `DocumentTree` from `DocumentParser`; `DOMTree` reads and `NodeID` from `DOM`; `MIMEType`, `ResourceMetadata`, and `MIMETypeSniffer` from `MIMESniffing`; `Encoding` from `TextEncoding`; `WebURL` from `WebURL`. Foundation (`URLSession`, `FileManager`) and UniformTypeIdentifiers (a file extension's MIME type) from the system.

## Conformance

Run `script/bootstrap` once, then `script/test`. Each conformance test prints `CONFORMANCE <upstream file>: <passing>/<total> passing`.

- html5lib-tests `encoding/tests1.dat`, `tests2.dat`, `test-yahoo-jp.dat`, at the commit `HTMLParser` pins: each document is loaded from its bytes with no `Content-Type` and the windows-1252 default, and the encoding it ends up with is compared. 82 of 82 pass. `encoding/scripted/tests1.dat` needs `document.write()` and is not run.
- web-platform-tests MIME type data (978 of 978) moved to `MIMESniffing` with the parser.
- web-platform-tests pages, at the commit `DocumentParser` pins, loaded from `Suites/wpt` as the test server sends them: with the `Content-Type` of a `.headers` file beside the page, or as `text/html` with no `charset`. 129 of 141 pass.
- The `html/syntax/charset/*.html` reftests: the page is loaded and its paragraph starting `Test:` must read `ж` exactly when its reference is a `match`.
- `html/syntax/xmldecl/xmldecl-1.html` and `xmldecl-2.html`: the pages are parsed for their `div` classes (the expected encoding) and `iframe` sources (the pages to load). `xmldecl-3.html` needs a server that trickles bytes.
- Pages that report through JavaScript, ported by hand to `Tests/Fixtures/WPT/`, one JSON file per upstream file at its path plus `.json`. Each case names the upstream test, the page it loads (the test itself or its frame's resource), and the expected encoding and an element's text or attribute. Ported: `encoding/bom-handling.html`, `remove-only-one-bom.html`, `sniffing.html`, `utf-32.html`, `utf-32-from-win1252.html` (the HTML resources; the XML ones need an XML loader), `html/syntax/charset/meta-*.html`, and `html/syntax/parsing-html-fragments/the-input-byte-stream-*.html`.
- Not used: `html/syntax/charset/` `inheritance-*`, `with-inheritance.html`, `without-inheritance.html`, and `xhr.html` (frames, `XMLHttpRequest`, and same-origin inheritance), and `encoding/` tests that need `XMLHttpRequest`, forms, or encoders.

The ratchet: `Tests/ExpectedFailures/` mirrors upstream paths, one text file per upstream file, one failing case per line. A missing file means none. The run fails on an unlisted failure and on a listed case that passes. `DOCUMENTLOADER_UPDATE_EXPECTED_FAILURES=1 script/test` rewrites the lists; check that the diff only removes lines.

The expected failures, and why:

- `html/syntax/charset/in-script.html`, `in-style.html`, `in-title.html`: the prescan does not know about raw text elements, so it finds the `meta` inside them, as the standard says. The folder's README says these tests follow what WebKit and Blink have in common with whatwg/html#6962, not the standard.
- `after-head-after-1kb.html`, `after-head-after-1kb-crlf.html`, `after-bogus-after-1kb.html`, `in-template-after-1kb.html`, `in-noscript-after-template-after-1kb.html`: a `meta` past the first 1024 bytes and outside `head` (or in a `template` there). The standard's "in head" rules for `meta`, which "in body" defers to, change the encoding; WebKit and Blink do not. Same README.
- `html/syntax/xmldecl/xmldecl-2.html`, the four `kilobyte-plus-one-*` pages: the XML declaration ends past byte 1024, and "get an XML encoding" runs on the same 1024 bytes as the prescan.

## Seams

- **Changing the encoding while parsing** needs an incremental parser. Until then the whole document is parsed once, and if the parser made a `meta` that changes a tentative encoding, it is parsed again (`HTMLDocumentParse`). When `HTMLTreeBuilder` takes input in chunks, the change belongs at the `meta` start tag, with step 5's on-the-fly switch when the bytes so far decode the same.
- **Fetch** replaces `URLSessionTransport` and `HTTPTransport`, and the reading of `file` URLs: requests with headers and methods, CORS, referrer policy, cookies, the cache, and network errors as the standard defines them. The loader only needs a final URL, a `Content-Type` value, and a body.
- **No-sniff**: `X-Content-Type-Options: nosniff` turns off sniffing for scriptable types. The transport hands over no headers but `Content-Type`, so `ResourceMetadata.isNoSniff` is always false here until Fetch's response replaces `TransportResponse`.
- **Documents that are not HTML**: a sniffed `text/plain`, XML, or image is `unsupportedMIMEType`. HTML's loaders for plain text (a `pre` element), XML, and media documents go here.
- **Steps 2, 6, and 7 of encoding sniffing** (a user's override, a same-origin parent document's encoding, a remembered encoding) need a browsing context; `defaultEncoding` is where a caller can pass the parent's encoding today.
- **The document node** should carry the URL, encoding, and content type once the DOM has fields for them; today they travel beside it in `LoadedDocument`.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **Responses are sniffed as in a browsing context** (MIME Sniffing section 8.1, the MIME type sniffing algorithm), with the supplied type extracted from `Content-Type` and the apache bug flag on its last value. A response or file with no usable type is HTML only when the unknown-type rules say so; a sniffed `text/plain` is refused like a labeled one. This supersedes "A response without a parsable `Content-Type` is HTML" below. Test harnesses that serve pages the way wptserve does (`.html` as `text/html`) and html5lib's encoding documents now pass `text/html` explicitly, which is what they always meant; `utf-16le-bom.html` got a `.headers` file, since a byte order mark alone sniffs as `text/plain`. A caller with bytes it knows are HTML (standard input to a tool, say) should pass `text/html` too.
- **`MIMEType` moved to `MIMESniffing`, and a `public typealias` keeps `DocumentLoader.MIMEType`.** The images package and Fetch need the same type. The alias keeps every caller that names `MIMEType` after `import DocumentLoader` compiling, with or without `import MIMESniffing` beside it (Swift resolves an alias to the type it names, not as a second candidate). Rejected: `@_exported import`, an underscored attribute that also re-exports everything else. This supersedes "MIME types are parsed here, not in a package of their own" below.
- **Expected encodings in web-platform-tests pages are read from the pages themselves where they say it in markup.** The charset reftests' `<link rel>` and the xmldecl tests' `div` classes are upstream's data; reading them with this package's own parser avoids hand-copying 100 expectations. Scripted tests are ported by hand to JSON (written once by a throwaway Ruby script from upstream's assertions, then checked by hand; the JSON is the source of truth). Rejected: copying the pages into fixtures (the suite is pinned and fetched, so a copy only rots).
- **A frame's parent encoding is modeled by `defaultEncoding`** in the `utf-32*.html` ports. Upstream loads the resources in an `iframe` of a UTF-8 or windows-1252 page, and step 6 of the sniffing algorithm returns the parent's encoding. A caller with a parent document can do the same.
- **The ratchet is per upstream file**, as in the other packages, so the reftests have one list each. Test names are upstream's test names; html5lib cases are named by number and the start of their first line, with bytes outside printable ASCII written `\xNN`.
- **A response without a parsable `Content-Type` is HTML**, and so is a file whose extension names no MIME type. The standard runs MIME sniffing there; until that exists, HTML is what this tool is for. A file's type comes from its extension through UniformTypeIdentifiers, which is what a browser does for `file` URLs.
- **Only `text/html` is loaded.** Anything else is `LoadingError.unsupportedMIMEType`, rather than parsed as HTML: Fetch's note on "extract a MIME type" says to treat a wrong essence as fatal, and plain text and XML documents have their own loaders in the standard.
- **UTF-8 detection is on for local input only** (`file` URLs, and `isLocal` for standard input), and only when every byte decodes as UTF-8 and at least one is not ASCII. The standard allows detection (step 8), discourages it for the network, and singles out UTF-8 detection over a whole local file as effective. Rejected: always (web pages would sniff differently from other engines), and never (every local UTF-8 file without a `meta` would read as windows-1252).
- **The default encoding is windows-1252**, the standard's suggestion for every locale its table does not list ("All other locales"). Rejected: UTF-8, which the standard suggests only for controlled environments, and which would read legacy pages without a declaration differently from other engines; a locale lookup, since the engine has no locale setting yet. It is a parameter.
- **The prescan stops after 1024 bytes**, the standard's encouragement, which is also where conforming documents must declare their encoding. Running out of those bytes is "running out of bytes": the prescan aborts and "get an XML encoding" runs on the same 1024 bytes. A `meta` later in the document is still honored by the reparse.
- **A comparison with a byte sequence that runs past the end does not match.** The UTF-16 XML declaration prefixes, `<!--`, and `<meta` followed by a space are compared only when enough bytes remain. The standard does not say; every such case then falls to a rule that runs out of bytes (or to the next byte), which ends the same way.
- **"Change the encoding" runs after a whole first parse**, on the first HTML `meta` in tree order (template contents included) that declares an encoding, and step 6 parses the bytes again from memory, certain. The standard's step 6 is exactly that, restarting without the network; the only difference from a streaming parser is which `meta` counts as first when one is foster-parented out of a table after another inside it, because `NodeID`s do not expose creation order. Rejected: recording it as a seam only, which would leave every `meta` past the first 1024 bytes ignored (ten html5lib cases and a reftest).
- **The confidence has two values.** The standard's third, irrelevant, is for input that never was bytes, which a loader does not see.
- **MIME types are parsed here, not in a package of their own.** The loader is the only user today. A Fetch package will need them too; then `MIMEType.swift`, `MIMETypeParser.swift`, and `MIMEType+Extract.swift` move to a `MIMEType` package with their tests.
- **`URLSessionTransport` uses an ephemeral session per request** and `data(from:)`, which follows redirects. No cookies or cache survive a load, so nothing outside the standard leaks in before Fetch exists. Rejected: `URLSession.shared` (its cache and cookie store are process-wide).
- **The transport is a protocol, `HTTPTransport`**, so tests use `FixtureTransport` (files in `Tests/Fixtures/Responses/` with WPT-style `.headers`, `Location` for a redirect) and never touch the network, and a Fetch package can replace it.
- **The document URL is a `WebURL`**, the engine's URL record, not Foundation's `URL`. Links on the page will be resolved against it with the WHATWG parser. Foundation's `URL` only appears inside `URLSessionTransport` and file reading.
- **The package is named `DocumentLoader`.** It collides with nothing in Foundation, SwiftUI, WebKit, or UniformTypeIdentifiers (checked against the SDK's headers and Swift interfaces), and neither do its public types. WebCore has a `DocumentLoader`, but it is not public API. Rejected: `Loader` (too vague next to `Fetch`), `Navigation` (a larger job that will use this), and `HTMLLoader`.
