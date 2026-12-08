# TextEncoding

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The [WHATWG Encoding Standard](https://encoding.spec.whatwg.org/) (plan component E2): the label-to-encoding table, BOM sniffing, the `decode`, `UTF-8 decode`, and `UTF-8 decode without BOM` hooks, and streaming decoders with the standard's exact error handling.
Encoders are out of scope except UTF-8.
It does not sniff encodings from content (`<meta charset>` prescan, HTTP `Content-Type`); that belongs to the HTML parser and the loader, which hand this package a label or an `Encoding`.
It imports nothing, not even Foundation.

## Contract

Exposed, all `Sendable` value types:

- `Encoding`: an enum with one case per encoding in the standard. `init?(label:)` is "get an encoding", `name` is the standard's name, `outputEncoding` is "get an output encoding".
- `Encoding.sniffBOM(_:)`: "BOM sniff". Returns the encoding a byte order mark announces, or `nil`.
- `Encoding.decode(_:)`: the "decode" hook. A byte order mark overrides the receiver. Never fails; errors become U+FFFD.
- `Encoding.utf8Decode(_:)`, `Encoding.utf8DecodeWithoutBOM(_:)`, `Encoding.utf8DecodeWithoutBOMOrFail(_:)`, `Encoding.utf8Encode(_:)`: the hooks for standards.
- `StreamingDecoder`: one decoder instance fed bytes in chunks. No byte order mark handling. `DecoderErrorMode` chooses between U+FFFD and throwing `DecodingFailure`.
- `TextDecoder`: the semantics of the JavaScript `TextDecoder` object (byte order mark stripping, `ignoreBOM`, `fatal`, `stream`), for the binding layer to wrap.

Consumed: nothing.

## Conformance

"Done" is defined by [web-platform-tests](https://github.com/web-platform-tests/wpt), folder `encoding`, pinned in `script/bootstrap` and fetched to `Suites/wpt`.
Run `script/bootstrap` once, then `script/test`.

Most of that folder is JavaScript, which this package cannot run. What is used, and how:

- Data files consumed directly from `Suites/wpt` have one Swift test file per upstream file or family in `Tests/TextEncodingTests/WPT/`.
- JavaScript tests ported by hand live in `Tests/Fixtures/WPT/`, one JSON file per upstream test file, at the same relative path plus `.json`. Each case names the upstream test it came from.
- The standard's own data files are in `Tests/Fixtures/Spec/` and are the oracle for the generated tables.

The ratchet: `Tests/Fixtures/ExpectedFailures/` mirrors upstream paths, one text file per upstream test file, one failing case name per line. A missing file means no expected failures. The run fails on a failure that is not listed and on a listed case that passes, so the lists only shrink.

What is used from `encoding/` so far:

| Upstream file | How |
| --- | --- |
| `api-basics.any.js` | ported: the decode cases |
| `api-invalid-label.any.js` | loop ported, data from `resources/encodings.js` |
| `api-replacement-encodings.any.js` | loop ported, data from `resources/encodings.js` |
| `iso-2022-jp-decoder.any.js` | ported |
| `legacy-mb-japanese/euc-jp/eucjp-decode*.html` (4 files) | the `eucjp_chars*.html` and `eucjp_errors.html` resources decoded from `Suites/wpt`; expectations of the errors test ported to `Tests/Fixtures/WPTData/` |
| `legacy-mb-japanese/iso-2022-jp/iso2022jp-decode*.html` (3 files) | the same, with `iso2022jp_*.html` |
| `legacy-mb-japanese/shift_jis/sjis-decode*.html` (9 files) | the same, with `sjis_*.html` |
| `legacy-mb-korean/euc-kr/euckr-decode*.html` (11 files) | the `euckr_chars*.html` and `euckr_errors.html` resources decoded from `Suites/wpt`; expectations of the errors test ported to `Tests/Fixtures/WPTData/` |
| `legacy-mb-schinese/gb18030/gb18030-decoder.any.js` | explicit cases ported to `Tests/Fixtures/WPTData/`; the ranges loop ported, data from `resources/ranges.js` |
| `legacy-mb-schinese/gbk/gbk-decoder.any.js` | loop ported, its two tables ported to `Tests/Fixtures/WPTData/` |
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

Not ported, because they test the JavaScript binding rather than decoding: attribute existence and types, `SharedArrayBuffer` variants, `idlharness`, `textdecoder-arguments`, `textdecoder-copy`, the `TextEncoder` and `encodeInto` tests, and `streams/` (`TextDecoderStream`). The attribute defaults are covered in `TextDecoderTests.swift`.

Not used, because they need a document loader, a network stack, or an encoder, none of which this package has: `bom-handling.html`, `remove-only-one-bom.html`, `sniffing.html`, `utf-32.html`, `utf-32-from-win1252.html`, `json-document-utf8.html`, the `eof-*.html` reftests, `unsupported-encodings.any.js` (the fallback it tests is `XMLHttpRequest`'s), `single-byte-decoder-iframe.window.js`, `unsupported-labels.window.js`, and every `*-encode-*` and `*-encoder.*` test.

Each test prints a line `CONFORMANCE <upstream file>: <passing>/<total> passing`, and writes the counts to `.build/conformance/` under the name `wpt encoding` with `Support/ConformanceResult.swift` (a copy of the repo's template), for the repo's conformance report. The per-case outcome the ratchet checks is `ConformanceCaseResult`.

## Status and next steps

Every encoding in the standard has its decoder, and there are no expected failures.

Next, in rough order of value:

1. Encoders for the legacy encodings ("encode", "get an encoder", "encode or fail", with the "html" error mode). URL parsing and HTML form submission need them. The `*-encode-*` and `*-encoder.*` web-platform-tests then become usable, and the index tables already here are the encoders' input.
2. A fast path for runs of ASCII in `StreamingDecoder`, and for UTF-8 in general. The decoders go one byte at a time through an existential, which is correct and slow.
3. `TextDecoderStream` and `TextEncoderStream` semantics, once the Streams package exists.
4. When a loader exists: run the document-level tests listed above against it.

Generated code: `Sources/TextEncoding/Generated/` is written by `script/generate-tables` (Ruby; run it as `rv run script/generate-tables`). Never edit those files by hand.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- The `wpt encoding` row's upstream total is the whole `encoding` directory (issue 583). `WPTFilesRun` lists the upstream files the ratchets run, each counted as its cases; every ratchet checks that its file is listed. Every other test file is reported as not run yet with its subtests, counted by running it in JavaScriptCore through the test-only dependency on `WPTSubtests`. Most of them are the legacy encoders' form and `href` tests (about 767,000 subtests), which this package, having only decoders, cannot pass, so the row fell from 372,154 of 372,154 to 372,154 of about 1,140,000. Each file is counted in one global scope; a file the counter finds no subtest in counts one; a lower bound (`idlharness.any.js`) is reported as it is. Rejected: leaving the encoders out of the row because no encoder exists yet, which is exactly what the total should show. The five files about decoding a document (BOM handling, sniffing, UTF-32) are left out: DocumentLoader ports them and reports them in its own row, and the area should count each file once.

- **Long ported fixtures were transcribed with throwaway scripts, which are not checked in.** `gb18030-decoder.any.js`, `iso-2022-jp-decoder.any.js`, and `textdecoder-mistakes.any.js` are lists of dozens of vectors. Their JSON fixtures were written by one-off Ruby scripts (the vectors copied into the script as data, or read from the upstream `decode(...)` lines) and the case counts checked against upstream by hand. The fixture is the source of truth from then on; when upstream changes a test, edit the JSON. Rejected: checking the scripts in (they parse JavaScript with regular expressions and would rot), and running them in the build (the suite is pinned, and a silent re-port could move expectations).
- **`textdecoder-mistakes.any.js` confirms the `encoderMappings` choice.** Its "WPT mislabels" tests say the `data-cp` of U+00A5, U+203E, and U+2212 in the Japanese character files does not match what the bytes decode to, which is exactly what the manifests' `encoderMappings` encode.
- **The legacy multi-byte character tests expect each span to decode to its `data-cp`.** Upstream compares a span's text with the output of a JavaScript reference decoder run on `data-bytes`. Porting those decoders would test this package's decoders against a second copy of the same algorithm; `data-cp` is the code point the bytes were encoded from, so it is an independent oracle. Where the standard's encoder maps a code point to bytes that decode to a different one (U+00A5 to 0x5C in the Japanese encodings, for example), the folder's manifest lists it under `encoderMappings`. Test names are `U+<data-cp> <data-bytes>`, shorter than upstream's.
- **Legacy multi-byte resources are decoded as whole files** with the "decode" hook, using the label in the file's `<meta charset>`, and the spans are cut out of the decoded text. That is what the browser does upstream, and it exercises sequences next to ASCII markup. Rejected: decoding each span's `data-bytes` alone, which never puts a `<` after a lead byte.
- **Multi-byte index tables are generated in parts of 3850 code points, one array per file**, joined when the index is first used. A single array literal for index gb18030 is about 2400 lines, far over SwiftLint's file length limit, and the lint config is shared. Rejected: disabling `file_length` in generated files or excluding `Generated/` from the package's `script/lint` (both weaken a check), and packing the table into a string literal (compact, but unreadable in review and a trick).
- **Multi-byte indexes are `[UInt32]`, all of them.** Only index Big5 has code points above U+FFFF, but one `CodePointIndex` type for five indexes is simpler than two, and the cost is about 175 KB of static data.
- **Ported tests that also need upstream data live in `Tests/Fixtures/WPTData/`**, not `Tests/Fixtures/WPT/`. Every JSON file under `WPT/` is run as-is by `WPTPortedTests`; a file under `WPTData/` is read by the one Swift test that combines it with data from `Suites/wpt`, so each upstream file still has exactly one ratchet check.
- **The decoder factory is split by the standard's families, with a table for the single-byte indexes.** One `switch` over all 40 encodings is the obvious code but exceeds SwiftLint's cyclomatic complexity limit, and the lint config is shared. `SingleByteIndex.indexes` is a one-entry-per-line table, and `Encoding.makeDecoder()` asks it first, then the legacy multi-byte family, then the rest. Rejected: disabling the rule inline, and turning the function into a computed property (the rule only looks at functions), both of which dodge the check instead of meeting it.
- **Index tables are `[UInt16]` literals with 0xFFFF for "no code point".** U+FFFF is a noncharacter no index maps to. Rejected: `[UInt16?]` (twice the memory, and the big multi-byte tables will want the same representation), and U+FFFD as the marker (fatal mode has to tell an unmapped pointer from a mapped U+FFFD, which gb18030 has).
- **Index files are committed in `Tests/Fixtures/Spec/`**, unmodified, as both generator input and test oracle; web-platform-tests does not ship them. The single-byte tests compare every byte of every encoding against them.
- **A decoder that finishes before its input ends stays finished until the stream is flushed.** The replacement decoder returns finished on its second byte. `StreamingDecoder` then ignores the rest of that chunk and every later chunk, so a whole stream yields one U+FFFD, as "process a queue" does for the whole input. Rejected: starting a new decoder instance on the next chunk, which would emit one U+FFFD per chunk.
- **Tests written for this package are JSON fixtures too** (`Tests/Fixtures/Decoding/` for `TextDecoder` scripts, `Tests/Fixtures/Hooks/` for the hooks), in the same format as the ported web-platform-tests cases, with bytes and scalar values in hexadecimal. Inline byte arrays remain only in tests of the API's shape.
- **Encodings without a decoder yet decoded every byte to an error (no longer applies).** While the legacy decoders landed one family per PR, an encoding whose decoder was not written yet used `PendingDecoder`, which reported an error for each byte. Rejected: trapping (a crash on web content), and a failable or throwing decoder constructor (an API that would have had to be removed again). `PendingDecoder` was deleted with the Japanese decoders; every encoding now has its decoder.
- **Two streaming types: `StreamingDecoder` and `TextDecoder`.** The standard has two different byte order mark behaviours: the `decode` hook (a mark overrides the encoding) and the `TextDecoder` API (a mark matching the decoder's own encoding is stripped unless `ignoreBOM`). `StreamingDecoder` does neither and is the building block; `TextDecoder` adds the API behaviour; a loader that needs a streaming `decode` hook calls `Encoding.sniffBOM` on the first bytes and then uses a `StreamingDecoder`. Rejected: one type with flags for every combination.
- **Decoders follow the standard's handler algorithms step by step**, one byte in, `finished`/scalars/`error`/`continue` out, with a restore queue for the bytes the standard pushes back. Rejected: hand-optimized bulk decoders; correct before fast, and the step-by-step shape is reviewable against the standard.
- **Decoders are written here, not taken from the system.** Evaluated on macOS 27.2 (Xcode 27.2 SDK); the three findings follow.
- Evaluation, ICU: the SDK's `ICU` module ships no converter API at all (no `unicode/ucnv.h`; only `uchar`, `uidna`, `uregex`, `ustring`, `utext`, `utf*`), so it cannot decode.
- Evaluation, Foundation `String(data:encoding:)` and CoreFoundation `CFStringCreateWithBytes`: all-or-nothing. Any malformed input returns `nil` instead of U+FFFD, there is no streaming, and unmapped bytes fail the whole string (windows-1252 0x81 returns `nil`; the standard maps it to U+0081). Tables differ too: KOI8-U differs in 2 code points, `kCFStringEncodingShiftJIS` maps 0x5C 0x7E to U+00A5 U+203E, Big5-HKSCS 0x87 0x40 and EUC-JP 0x8F 0xA2 0xAF fail, ISO-2022-JP passes 0x0E through, UTF-16 drops a trailing odd byte silently.
- Evaluation, Swift standard library `String(decoding:as: UTF8.self)`: its U+FFFD placement matched the standard on every case tried, but it has no streaming and no fatal mode, so it is used only as an oracle in tests.
- **Label lookup is ASCII-only and hand-rolled**: strip TAB, LF, FF, CR, SPACE; lowercase A to Z only. Unicode-aware `lowercased()` would wrongly match labels such as "utf-8" written with U+212A KELVIN SIGN.
- **Enum case names**: `iso8859Part2` (ISO/IEC 8859 calls them parts) because SwiftLint forbids underscores and `iso88592` is unreadable; initialisms keep their case (`eucJP`, `utf16BE`, `shiftJIS`).
- **Package and module name `TextEncoding`, not `Encoding`.** The main type has to be called `Encoding`, and a module that contains a type of its own name cannot be used for qualification (`Encoding.Encoding` resolves `Encoding` to the type), which Swift has no fix for. `String.Encoding` in Foundation is nested, so it only shadows inside `extension String`; clients there write `TextEncoding.Encoding`. Rejected: module `Encoding` with a differently named main type (`TextEncodingKind`, `WHATWGEncoding`), which makes every call site worse to avoid a problem a module name solves.
