# MIMESniffing

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The [MIME Sniffing Standard](https://mimesniff.spec.whatwg.org/), shared by every package that handles a resource's type: the MIME type record with parsing and serialization, the MIME type groups, Fetch's "extract a MIME type" from `Content-Type`, the pattern tables, and the algorithms that compute a resource's MIME type from its first bytes and its metadata (the MIME type sniffing algorithm, the rules for unknown types, text or binary, and the image, audio or video, and font contexts).

Not here: fetching, reading `Content-Type` or `X-Content-Type-Options` out of a header list (Fetch hands over the value and the no-sniff flag), deciding what a computed type means for a document (the loader), and decoding anything.

## Contract

Exposed, all `Sendable`:

- `MIMEType`: `type`, `subtype`, `parameters` (`Parameter`: `name`, `value`), `init?(parsing:)`, `init(type:subtype:parameters:)`, `essence`, a parameter subscript (ASCII case-insensitive name), `serialized` (also `description`), and `extract(fromContentType:)` for the value of a header list's `Content-Type` headers joined by a comma and a space.
- The groups: `isImage`, `isAudioOrVideo`, `isFont`, `isZIPBased`, `isArchive`, `isXML`, `isHTML`, `isScriptable`, `isJavaScript`, `isJSON`, and `MIMEType.isJavaScriptEssenceMatch(_:)`.
- `ResourceMetadata`: `suppliedMIMEType`, `checksForApacheBug`, `isNoSniff`; `init(contentType:isNoSniff:)` for a resource retrieved over HTTP.
- `MIMETypeSniffer`: `computedMIMEType(of:metadata:)` (the MIME type sniffing algorithm, which is also sniffing in a browsing context), `unknownMIMEType(of:sniffsScriptable:)`, `textOrBinary(_:)`, `matchImageTypePattern(_:)`, `matchAudioOrVideoTypePattern(_:)`, `matchFontTypePattern(_:)`, `matchArchiveTypePattern(_:)`, and the context rules `imageMIMEType(of:supplied:)`, `audioOrVideoMIMEType(of:supplied:)`, `fontMIMEType(of:supplied:)`. `supportedEssences` is what the user agent "supports"; `resourceHeaderLength` is 1445, and every method reads only that many bytes.

Consumed: nothing. The test target uses `TextEncoding` to name the encoding a `charset` parameter yields, as the WPT data expects.

## Conformance

Run `script/bootstrap` once, then `script/test`. Each conformance test prints `CONFORMANCE <upstream file>: <passing>/<total> passing`. web-platform-tests at commit `81d7e265a21b36ca4e752e6359d2024d8fffba78`, the one `DocumentParser`, `DocumentLoader`, and `Images` pin.

- `mimesniff/mime-types/resources/mime-types.json` and `generated-mime-types.json`: parsing, serializing, and the encoding of the `charset` parameter. 958 of 958.
- `mimesniff/mime-types/parsing.any.js`, the "(Request/Response)" tests of the inputs that are header values, run over the same two data files by `WPTParsingTests`: the type of a body whose one header is `Content-Type: <input>` is Fetch's "extract a MIME type", serialized. 928 of 930. The two failures, `x/x;,=x;bonus=x` and `x/x;x=,;bonus=x`, expect the whole value parsed as one MIME type, but extraction splits a header value at commas outside quotes, so the second half fails to parse and `x/x` is the result. Not run here: the "(Blob/File)" half (the File API) and the 15 inputs that are not header values, whose tests check that `Request` and `Response` throw (Fetch's header value check).
- `fetch/content-type/resources/content-types.json`: extracting a MIME type from several `Content-Type` headers. 20 of 20.
- `mimesniff/mime-types/resources/mime-groups.json`: every group of every type. 144 of 146: `application/font-off` (twice) is in upstream's font group, but the standard's list says `application/font-otf`; the standard wins.
- `mimesniff/sniffing/*.window.js`, ported by hand to `Tests/Fixtures/WPT/mimesniff/sniffing/`, one JSON file per upstream file: each case names the resource in `Suites/wpt`, the `Content-Type` wptserve sends with it, and the computed type the test's assertions imply. `html.window.js` 2 of 2; `mislabeled-binary-resource.tentative.window.js` 3 of 3 (its fourth test reads a `fetch()` response's header, which sniffing never changes, so it is not ported); `html-comment.tentative.window.js` 0 of 1: it proposes sniffing `<!--` followed by any byte, and the standard requires a tag-terminating byte.
- `mimesniff/media/media-sniff.window.js`, ported as code by `WPTMediaSniffingTests`. Seven audio files, each served with six `Content-Type` values, must load in `<audio>`: the rules for sniffing audio and video specifically, given the file's bytes and the extracted type, must compute an audio or video type. Those rules do not ask what the user agent supports, so the "Audio and video support" seam does not matter here. 37 of 42. The 5 failures are `flac.flac` with every type but `audio/ogg`, because the standard's audio and video patterns have no FLAC signature.
- The pattern tables and signatures are tested against `Tests/Fixtures/Sniffing/`, small files with each signature, written once by a throwaway Ruby script.

The ratchet: `Tests/ExpectedFailures/` mirrors upstream paths, one text file per upstream file, one failing case per line. `MIMESNIFFING_UPDATE_EXPECTED_FAILURES=1 script/test` rewrites the lists; check that the diff only removes lines.

## Seams

- **"Minimize a supported MIME type"** (section 4.2; the `minimizedMIMEType` field of `mime-types.json`) needs a definition of "supported" that the engine does not have yet. Add it with `supportedEssences` when preload or `Sec-Fetch-Dest`-like callers need it.
- **Reading the resource header in time**: the standard lets a user agent stop waiting for 1445 bytes after "a reasonable amount of time". Callers hand over the bytes they have; a streaming loader decides when to stop waiting.
- **Audio and video support**: `supportedEssences` holds no audio or video type, so step 7 of the sniffing algorithm never sniffs past a supplied one. Add them when the engine plays media.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **Only what MIME Sniffing decides runs here** (issue 1021). Of `parsing.any.js`'s "(Request/Response)" tests, the ones that read a body's type test extraction and serialization, which live here; the ones that expect `new Request` to throw test Fetch's header value check, and `charset-parameter.window.js` tests HTML's encoding sniffing (a `charset` in `Content-Type` beats `<meta>`), which is DocumentLoader's. Neither package can be a dependency of this one's tests (both depend on this package), and checking them with a copy of the rule in the test would only test the copy. DocumentLoader runs `charset-parameter.window.js` and reports it under this row, so `WPTNotRunYetTests` lists it as run (issue 1161). The data files stay in the row until `parsing.any.js` runs whole.

- **The "wpt mimesniff" row's upstream total is the whole `mimesniff` directory** (issue 580). The data files' cases and the hand-ported sniffing files all report under it. `WPTNotRunYetTests` reports every test file no ratchet runs as not run yet with its subtests counted by `WPTSubtests` (a test-only dependency); at the pinned commit there are none, but a newer pin's new files land there. The ported files' upstream totals are counted the same way, so `mislabeled-binary-resource.tentative.window.js` is 3 run of 4. The data files' cases and `parsing.any.js` count the same cases twice; that inflates the total, but the row cannot show ✅ until `parsing.any.js` runs, which is the point. When it does, drop the data files from the row. `mime-groups.json` has no upstream test file and stays in the row as data. Rejected: one row per folder, where a data folder could show ✅ with most of the spec's tests never run. `fetch/content-type/resources` is the Fetch Standard's data and keeps its own row.
- **The conformance report gets every ratchet**, under "Networking", beside Fetch: MIME types and sniffing decide what a response is. Hand-ported cases count under the upstream file they came from, as the ratchet does.
- **The supplied type of an HTTP resource is Fetch's "extract a MIME type"**, not section 5.1's bare last `Content-Type` value. Fetch and HTML hand sniffing the extracted type, and the two agree for a single header; with several, extraction is what browsers do. The apache bug flag is still checked on the last value, byte for byte, as 5.1 says.
- **The slips in "signature for MP3 without ID3" are read as their intent.** Step 7 compares the frame size with `s - length`, never positive, so nothing would ever match; it is read as `length - s`. "Match an mp3 header" says the sync bytes fail only when both are wrong; it is read as both required. Its length check is taken from the header's offset, not from 0. "Parse an mp3 frame" picks "mp2.5-rates" when `version & 1` is set, which is MPEG-1, and "compute an mp3 frame size" gives the scale 72 to version 1, which is reserved; an MPEG-1 frame, the common MP3, gets the wrong size and is never matched (web-platform-tests' `media/mp3-raw.mp3`, made by ffmpeg, is not). MPEG-1 is read with "mp3-rates" and a scale of 144, MPEG-2 and 2.5 with "mp2.5-rates" and 72 (issue 1023). Rejected: the tables as written, which an earlier version used because they are well defined. WebM's "parse a vint" counts from `index` 0, read as the vint's first byte, and "matching a padded sequence" is read as zero bytes then "webm".
- **Supported types are the image table's types.** Steps 5 and 7 sniff past a supplied image or audio or video type only when the user agent supports it. Images decodes exactly the types the image table names (see Images' Decisions), and the engine plays no media. It is a property, so a caller can say otherwise.
- **Sniffing lives here, not in Fetch.** It is the MIME Sniffing Standard, it works on bytes and a supplied type alone, and the loader and Images both need it without needing Fetch. Fetch itself never sniffs a response's type; HTML does, after fetching.
- **The image table carries AVIF and HEIC rows**, moved from Images with the byte pattern matcher: the unknown-type rules run the same table, and one user agent should sniff images one way. An ISO base media file whose `ftyp` major brand is `avif` or `avis` is `image/avif`; `heic` or `heix` is `image/heic`. The standard lets a user agent add types its table does not have, and says not to add patterns for types it has.
- **Tag rows of the unknown-type table are two rows each**, one per tag-terminating byte (space and `>`), so `BytePattern` stays the standard's pattern matching algorithm with no special case for "TT".
- **`MIMEType` keeps its name and moved here from DocumentLoader, with its tests and conformance data.** It is the standard's own term and is checked against Foundation (whose `MIMEType` is only a property of `URLResponse`), SwiftUI, and UniformTypeIdentifiers (`UTType`). DocumentLoader and Images keep `public typealias MIMEType` so their callers compile unchanged.
- **The package is named `MIMESniffing`**, after the standard it implements. Not `MIMEType`: a module with the same name as a type in it makes `MIMEType.X` ambiguous. No module or top-level type of that name exists in Foundation, SwiftUI, UniformTypeIdentifiers, Network, or WebKit (checked against the macOS 27.2 SDK's headers and Swift interfaces).
