# MIMESniffing

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The [MIME Sniffing Standard](https://mimesniff.spec.whatwg.org/), shared by every package that handles a resource's type: the MIME type record with parsing and serialization, the MIME type groups, Fetch's "extract a MIME type" from `Content-Type`, the pattern tables, and the algorithms that compute a resource's MIME type from its first bytes and its metadata (the MIME type sniffing algorithm, the rules for unknown types, text or binary, and the image, audio or video, and font contexts).

Not here: fetching, reading `Content-Type` or `X-Content-Type-Options` out of a header list (Fetch hands over the value and the no-sniff flag), deciding what a computed type means for a document (the loader), and decoding anything.

## Contract

Exposed, all `Sendable`:

- `MIMEType`: `type`, `subtype`, `parameters` (`Parameter`: `name`, `value`), `init?(parsing:)`, `init(type:subtype:parameters:)`, `essence`, a parameter subscript (ASCII case-insensitive name), `serialized` (also `description`), and `extract(fromContentType:)` for the value of a header list's `Content-Type` headers joined by a comma and a space.
  `splitHeaderValue(_:)` is Fetch's "get, decode, and split" of a header value, public for packages that split other headers and cannot depend on Fetch (WebSecurity's `X-Frame-Options` tests).
- The groups: `isImage`, `isAudioOrVideo`, `isFont`, `isZIPBased`, `isArchive`, `isXML`, `isHTML`, `isScriptable`, `isJavaScript`, `isJSON`, and `MIMEType.isJavaScriptEssenceMatch(_:)`.
- `ResourceMetadata`: `suppliedMIMEType`, `checksForApacheBug`, `isNoSniff`; `init(contentType:isNoSniff:)` for a resource retrieved over HTTP.
- `MIMETypeSniffer`: `computedMIMEType(of:metadata:)` (the MIME type sniffing algorithm, which is also sniffing in a browsing context), `unknownMIMEType(of:sniffsScriptable:)`, `textOrBinary(_:)`, `matchImageTypePattern(_:)`, `matchAudioOrVideoTypePattern(_:)`, `matchFontTypePattern(_:)`, `matchArchiveTypePattern(_:)`, and the context rules `imageMIMEType(of:supplied:)`, `audioOrVideoMIMEType(of:supplied:)`, `fontMIMEType(of:supplied:)`.
  `supportedEssences` is what the user agent "supports"; `resourceHeaderLength` is 1445, and every method reads only that many bytes.

For pages: `PageMIMETypes`, in a product of its own, `DocumentMIMETypes`, is `ScriptEngineInterface`'s `MIMETypeParsing` over `MIMEType`, which reads the types of a page's request and response bodies.

Consumed: Infra's ASCII lowercase, for type, subtype, and parameter names.
HTTP whitespace and HTTP token code points are Fetch's terms, not Infra's, so they stay here.
The test target uses `TextEncoding` to name the encoding a `charset` parameter yields, as the WPT data expects.

## Conformance

Run `script/bootstrap` once, then `script/test`.
Each conformance test prints `CONFORMANCE <upstream file>: <passing>/<total> passing`. web-platform-tests at commit `81d7e265a21b36ca4e752e6359d2024d8fffba78`, the one `DocumentParser`, `DocumentLoader`, and `Images` pin.
Subtests are counted from scripts read only from the folders `script/bootstrap` fetches (`WPTConformance.fetchedFolders`); a file whose helper lies outside them counts as a lower bound.
How many pass is on [the conformance site's "wpt mimesniff" page](https://oncemoreintotheabyss.github.io/browser/spec/networking/wpt-mimesniff/).

- `mimesniff/mime-types/resources/mime-types.json` and `generated-mime-types.json`: parsing, serializing, and the encoding of the `charset` parameter.
- `mimesniff/mime-types/parsing.any.js`, the "(Request/Response)" tests of the inputs that are header values, run over the same two data files by `WPTParsingTests`: the type of a body whose one header is `Content-Type: <input>` is Fetch's "extract a MIME type", serialized.
  `x/x;,=x;bonus=x` and `x/x;x=,;bonus=x` expect the whole value parsed as one MIME type, but extraction splits a header value at commas outside quotes, so the second half fails to parse and `x/x` is the result: they are upstream errata in `Tests/UpstreamErrata/`, which `WPTParsingTests` applies itself.
  Only these subtests are reported here, with an upstream total of their own (#1300): Fetch runs the page whole through WPTTestharness and reports the rest, "Loading data…", the "(Blob/File)" half, and the inputs that are not header values, whose tests check that `Request` and `Response` throw (Fetch's header value check).
- `fetch/content-type/resources/content-types.json`: extracting a MIME type from several `Content-Type` headers.
  Checked but not reported: Fetch reports these cases under `response.window.js`, the test file that reads them.
- `mimesniff/mime-types/resources/mime-groups.json`: every group of every type.
  `application/font-off` (twice) is in upstream's font group, but the standard's list says `application/font-otf`: they are upstream errata in `Tests/UpstreamErrata/`, checked as `font-otf`.
- `mimesniff/sniffing/*.window.js`, ported by hand to `Tests/Fixtures/WPT/mimesniff/sniffing/`, one JSON file per upstream file: each case names the resource in `Suites/wpt`, the `Content-Type` wptserve sends with it, and the computed type the test's assertions imply.
  `html.window.js`; `mislabeled-binary-resource.tentative.window.js`, whose test that reads a `fetch()` response's header, which sniffing never changes, Fetch runs and reports under this row (#1632), so only the ported tests are reported here; `html-comment.tentative.window.js`, which proposes sniffing `<!--` followed by any byte where the standard requires a tag-terminating byte, and which this package follows, as browsers do (whatwg/mimesniff#205).
- `mimesniff/media/media-sniff.window.js`, ported as code by `WPTMediaSniffingTests`.
  Seven audio files, each served with six `Content-Type` values, must load in `<audio>`: the rules for sniffing audio and video specifically, given the file's bytes and the extracted type, must compute an audio or video type.
  Those rules do not ask what the user agent supports, so the "Audio and video support" seam does not matter here.
- The pattern tables and signatures are tested against `Tests/Fixtures/Sniffing/`, small files with each signature, written once by a throwaway Ruby script.

The ratchet is ConformanceRunner's (see its `AGENT.md` for the shared switches; `CONFORMANCE_RATCHET=tighten script/test` drops cases that now pass).
`Tests/ExpectedFailures/` mirrors upstream paths, one text file per upstream file, one failing case per line.
`Tests/SupportDecisions/` mirrors them too: `media-sniff.window.js`'s FLAC cases are supported ahead of the standard (issue 1141).
A file ported by hand runs over its upstream subtests, found by name with `WPTSubtestCases`: a subtest with a ported case of the same name has its outcome, and the rest are skipped with a reason.
A ported case whose name upstream no longer has fails the test.

## Seams

- **"Minimize a supported MIME type"** (section 4.2; the `minimizedMIMEType` field of `mime-types.json`) needs a definition of "supported" that the engine does not have yet.
  Add it with `supportedEssences` when preload or `Sec-Fetch-Dest`-like callers need it.
- **Reading the resource header in time**: the standard lets a user agent stop waiting for 1445 bytes after "a reasonable amount of time".
  Callers hand over the bytes they have; a streaming loader decides when to stop waiting.
- **Audio and video support**: `supportedEssences` holds no audio or video type, so step 7 of the sniffing algorithm never sniffs past a supplied one.
  Add them when the engine plays media.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
