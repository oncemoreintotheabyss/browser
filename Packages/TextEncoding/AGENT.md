# TextEncoding

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The [WHATWG Encoding Standard](https://encoding.spec.whatwg.org/) (plan component E2): the label-to-encoding table, BOM sniffing, the `decode`, `UTF-8 decode`, and `UTF-8 decode without BOM` hooks, and streaming decoders with the standard's exact error handling.
Encoders too: "get an encoder", "encode", and "encode or fail".
It does not sniff encodings from content (`<meta charset>` prescan, HTTP `Content-Type`); that belongs to the HTML parser and the loader, which hand this package a label or an `Encoding`.
It imports nothing but Infra, not even Foundation.

## Contract

Exposed, all `Sendable` value types:

- `Encoding`: an enum with one case per encoding in the standard.
  `init?(label:)` is "get an encoding", `name` is the standard's name, `outputEncoding` is "get an output encoding".
- `Encoding.sniffBOM(_:)`: "BOM sniff".
  Returns the encoding a byte order mark announces, or `nil`.
- `Encoding.decode(_:)`: the "decode" hook.
  A byte order mark overrides the receiver.
  Never fails; errors become U+FFFD.
- `Encoding.utf8Decode(_:)`, `Encoding.utf8DecodeWithoutBOM(_:)`, `Encoding.utf8DecodeWithoutBOMOrFail(_:)`, `Encoding.utf8Encode(_:)`: the hooks for standards.
- `Encoding.encode(_:)`: the "encode" hook, in the "html" error mode (a scalar value the encoding lacks becomes "&#NNN;"), with the output encoding.
- `StreamingEncoder`: one encoder instance.
  `encodeOrFail(_:into:)` is "encode or fail": it stops at a scalar value the encoding lacks, returns it, and carries on from there on the next call, which is what the URL parser's "percent-encode after encoding" needs.
- `StreamingDecoder`: one decoder instance fed bytes in chunks.
  No byte order mark handling.
  `DecoderErrorMode` chooses between U+FFFD and throwing `DecodingFailure`.
- `TextDecoder`: the semantics of the JavaScript `TextDecoder` object (byte order mark stripping, `ignoreBOM`, `fatal`, `stream`), for the binding layer to wrap.

For pages: `PageEncodings`, in a product of its own, `DocumentEncodings`, is `ScriptEngineInterface`'s `TextEncodings` over these, which a page's `TextDecoder` and `TextEncoder` go through.

Consumed: Infra's ASCII whitespace stripping and ASCII lowercase, for labels.

## Conformance

"Done" is defined by [web-platform-tests](https://github.com/web-platform-tests/wpt), folder `encoding`, pinned in `script/bootstrap` and fetched to `Suites/wpt`.
Run `script/bootstrap` once, then `script/test`.

Most of that folder is JavaScript, which this package cannot run.
What is used, and how:

- Data files consumed directly from `Suites/wpt` have one Swift test file per upstream file or family in `Tests/TextEncodingTests/WPT/`.
- JavaScript tests ported by hand live in `Tests/Fixtures/WPT/`, one JSON file per upstream test file, at the same relative path plus `.json`.
  Each case names the upstream test it came from.
- The standard's own data files are in `Tests/Fixtures/Spec/` and are the oracle for the generated tables.

The ratchet is ConformanceRunner's: `Tests/ExpectedFailures/wpt/` mirrors upstream paths, one text file per upstream test file, one failing case name per line.
A missing file means no expected failures.
The run fails on a failure that is not listed and on a listed case that passes, so the lists only shrink; `CONFORMANCE_RATCHET=tighten` drops the cases that pass.

What is used from `encoding/` so far:

| Upstream file | How |
| --- | --- |
| `api-basics.any.js` | ported: the decode cases |
| `api-invalid-label.any.js` | loop ported, data from `resources/encodings.js` |
| `api-replacement-encodings.any.js` | loop ported, data from `resources/encodings.js` |
| `big5-encoder.html` | ported to `Tests/Fixtures/WPTEncode/` |
| `iso-2022-jp-decoder.any.js` | ported |
| `iso-2022-jp-encoder.html` | ported to `Tests/Fixtures/WPTEncode/`, the expected query percent-decoded |
| `legacy-mb-japanese/*/*-encode-*.html` (34 files) | as the EUC-KR encode tests |
| `legacy-mb-japanese/iso-2022-jp/iso2022jp-encode-form-errors-stateful.html` | ported to `Tests/Fixtures/WPTEncode/` |
| `legacy-mb-japanese/euc-jp/eucjp-decode*.html` (4 files) | the `eucjp_chars*.html` and `eucjp_errors.html` resources decoded from `Suites/wpt`; expectations of the errors test ported to `Tests/Fixtures/WPTData/` |
| `legacy-mb-japanese/iso-2022-jp/iso2022jp-decode*.html` (3 files) | the same, with `iso2022jp_*.html` |
| `legacy-mb-japanese/shift_jis/sjis-decode*.html` (9 files) | the same, with `sjis_*.html` |
| `legacy-mb-korean/euc-kr/euckr-encode-*.html` (15 files) | each subtest's code point and expected bytes read from its name, which WPTSubtests gets by running the file, and the code point encoded with the "encode" hook |
| `legacy-mb-korean/euc-kr/euckr-decode*.html` (11 files) | the `euckr_chars*.html` and `euckr_errors.html` resources decoded from `Suites/wpt`; expectations of the errors test ported to `Tests/Fixtures/WPTData/` |
| `legacy-mb-schinese/gb18030/gb18030-decoder.any.js` | explicit cases ported to `Tests/Fixtures/WPTData/`; the ranges loop ported, data from `resources/ranges.js` |
| `legacy-mb-schinese/gb18030/gb18030-encoder.html` | ported to `Tests/Fixtures/WPTEncode/`, with the cases of its ranges loop |
| `legacy-mb-schinese/gbk/gbk-decoder.any.js` | loop ported, its two tables ported to `Tests/Fixtures/WPTData/` |
| `legacy-mb-schinese/gbk/gbk-encoder.html` | ported to `Tests/Fixtures/WPTEncode/` |
| `legacy-mb-tchinese/big5/big5-enc-ascii.html` | ported to `Tests/Fixtures/WPTEncode/` |
| `legacy-mb-tchinese/big5/big5-encode-*.html` (16 files) | as the EUC-KR encode tests; the one without a `.headers` file by its `<meta charset>` |
| `legacy-mb-tchinese/big5/big5-decode*.html` (7 files) | the `big5_chars*.html` and `big5_errors.html` resources decoded from `Suites/wpt`; expectations of the errors test ported to `Tests/Fixtures/WPTData/` |
| `replacement-encodings.any.js` | loop ported, calling the "decode" hook where upstream uses `XMLHttpRequest` |
| `single-byte-decoder.any.js` | loop ported, labels and indexes from `resources/encodings.js` and `resources/single-byte-decoder.js`; the `XMLHttpRequest` half calls the "decode" hook |
| `textdecoder-byte-order-marks.any.js` | ported |
| `textdecoder-eof.any.js` | ported |
| `textdecoder-fatal-single-byte.any.js` | loop ported, its table of unmapped bytes ported to `Tests/Fixtures/WPTData/` |
| `textdecoder-fatal-streaming.any.js` | ported |
| `textdecoder-fatal.any.js` | ported |
| `textdecoder-ignorebom.any.js` | ported |
| `textdecoder-labels.any.js` | loop ported, data from `resources/encodings.js` |
| `textdecoder-mistakes.any.js` | ported, except the two tests that compare one decoder with another (ISO-8859-8-I with ISO-8859-8, GBK with gb18030) and the two label tests; the index and label tests here cover those |
| `textdecoder-streaming.any.js` | ported: the `ArrayBuffer` half |
| `textdecoder-utf16-surrogates.any.js` | ported |

Run whole, as a browser would, by `WPTPageTests`: `api-surrogates-utf8.any.js`, `encodeInto.any.js` (its `SharedArrayBuffer` cases fail: the page's JavaScriptCore has no shared memory, and one needs `MessageChannel`), `encodeInto-tail-unmodified.any.js`, `textdecoder-arguments.any.js`, `textdecoder-copy.any.js`, `textencoder-constructor-non-utf.any.js`, `textencoder-utf16-surrogates.any.js`, and the `streams/*.any.js` files, through the bindings' `TextDecoderStream` and `TextEncoderStream` (#1846).
They go through WPTTestharness, in JavaScriptCore, whose `TextDecoder` and `TextEncoder` reach this package through ScriptEngineInterface's `TextEncodings` seam (`PageEncodings`), judged by upstream's `testharness.js`.
`WPTPageRatchet` matches their subtests to WPTSubtests' names.

`WPTFramePageTests` runs the files that load frames the same way, through the asynchronous run, whose iframes load their documents from the checkout (`CheckoutFetcher`): `unsupported-labels.window.js`, `streams/invalid-realm.window.js`, and `sharedarraybuffer.https.html`, which fails because the page's JavaScriptCore has no `SharedArrayBuffer` (#3780).

Not run yet, each skipped with what it needs: `idlharness.any.js`; `single-byte-decoder-iframe.window.js` and `json-document-utf8.html`, whose frames load wptserve's Python handlers; `streams/realms.window.js`, which sets `element.style`; and the four `eof-*.html` files, which are reftests.
The attribute defaults are covered in `TextDecoderTests.swift`.

Not used, because they need a document loader or a network stack, which this package does not have: `bom-handling.html`, `remove-only-one-bom.html`, `sniffing.html`, `utf-32.html`, `utf-32-from-win1252.html`, `json-document-utf8.html`, the `eof-*.html` reftests, `unsupported-encodings.any.js` (the fallback it tests is `XMLHttpRequest`'s), `single-byte-decoder-iframe.window.js`, and `unsupported-labels.window.js`.

Each test hands its `ConformanceCaseResult`s to `ConformanceRatchet`, which checks them with ConformanceRunner's `Ratchet.check` and writes the counts to `.build/conformance/` under the name `wpt encoding`, for the repo's conformance report.
`WPTNotRunYetTests` runs every other file through WPTSubtests' `WPTSubtestCases`, each subtest a skip that needs scripting.
Subtests are counted from scripts read only from the folders `script/bootstrap` fetches (`WPTNotRunYetTests.fetchedFolders`); a file whose helper lies outside them counts as a lower bound.

## Status and next steps

Every encoding in the standard has its decoder.
The expected failures are the bindings', not the decoders': JavaScriptCore has no `SharedArrayBuffer` here, and `TextDecoder.decode()` copies its input before converting its options.
Without shared memory, which JavaScriptCoreEngine records as a known limit (#3780), `/common/sab.js` throws for a `SharedArrayBuffer`: `textdecoder-copy.any.js` fails its `SharedArrayBuffer` case, and `streams/decode-utf8.any.js`, which calls it at its top level, has a harness error after its `ArrayBuffer` subtests (#3466); both stay expected failures until the project's own engine runs pages.
Every encoding the standard gives an encoder has it.

Next, in rough order of value:

1. A fast path for runs of ASCII in `StreamingDecoder`, and for UTF-8 in general.
   The decoders go one byte at a time through an existential, which is correct and slow.
2. When a loader exists: run the document-level tests listed above against it.

Generated code: `Sources/TextEncoding/Generated/` is written by `script/generate-tables` (Ruby; run it as `rv run script/generate-tables`).
Never edit those files by hand.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
