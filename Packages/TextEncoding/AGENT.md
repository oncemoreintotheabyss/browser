# TextEncoding

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The [WHATWG Encoding Standard](https://encoding.spec.whatwg.org/) (plan component E2): the label-to-encoding table, BOM sniffing, the `decode`, `UTF-8 decode`, and `UTF-8 decode without BOM` hooks, and streaming decoders with the standard's exact error handling.
Encoders too: "get an encoder", "encode", and "encode or fail".
It does not sniff encodings from content (`<meta charset>` prescan, HTTP `Content-Type`); that belongs to the HTML parser and the loader, which hand this package a label or an `Encoding`.
It imports nothing, not even Foundation.

## Contract

Exposed, all `Sendable` value types:

- `Encoding`: an enum with one case per encoding in the standard. `init?(label:)` is "get an encoding", `name` is the standard's name, `outputEncoding` is "get an output encoding".
- `Encoding.sniffBOM(_:)`: "BOM sniff". Returns the encoding a byte order mark announces, or `nil`.
- `Encoding.decode(_:)`: the "decode" hook. A byte order mark overrides the receiver. Never fails; errors become U+FFFD.
- `Encoding.utf8Decode(_:)`, `Encoding.utf8DecodeWithoutBOM(_:)`, `Encoding.utf8DecodeWithoutBOMOrFail(_:)`, `Encoding.utf8Encode(_:)`: the hooks for standards.
- `Encoding.encode(_:)`: the "encode" hook, in the "html" error mode (a scalar value the encoding lacks becomes "&#NNN;"), with the output encoding.
- `StreamingEncoder`: one encoder instance. `encodeOrFail(_:into:)` is "encode or fail": it stops at a scalar value the encoding lacks, returns it, and carries on from there on the next call, which is what the URL parser's "percent-encode after encoding" needs.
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

The ratchet is ConformanceRunner's: `Tests/ExpectedFailures/wpt/` mirrors upstream paths, one text file per upstream test file, one failing case name per line. A missing file means no expected failures. The run fails on a failure that is not listed and on a listed case that passes, so the lists only shrink; `CONFORMANCE_RATCHET=tighten` drops the cases that pass.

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

Not ported, because they test the JavaScript binding rather than decoding: attribute existence and types, `SharedArrayBuffer` variants, `idlharness`, `textdecoder-arguments`, `textdecoder-copy`, the `TextEncoder` and `encodeInto` tests, and `streams/` (`TextDecoderStream`). The attribute defaults are covered in `TextDecoderTests.swift`.

Not used, because they need a document loader or a network stack, which this package does not have: `bom-handling.html`, `remove-only-one-bom.html`, `sniffing.html`, `utf-32.html`, `utf-32-from-win1252.html`, `json-document-utf8.html`, the `eof-*.html` reftests, `unsupported-encodings.any.js` (the fallback it tests is `XMLHttpRequest`'s), `single-byte-decoder-iframe.window.js`, and `unsupported-labels.window.js`.

Each test hands its `ConformanceCaseResult`s to `ConformanceRatchet`, which checks them with ConformanceRunner's `Ratchet.check` and writes the counts to `.build/conformance/` under the name `wpt encoding`, for the repo's conformance report. `WPTNotRunYetTests` runs every other file through WPTSubtests' `WPTSubtestCases`, each subtest a skip that needs scripting.

## Status and next steps

Every encoding in the standard has its decoder, and there are no expected failures.
Every encoding the standard gives an encoder has it.

Next, in rough order of value:

1. A fast path for runs of ASCII in `StreamingDecoder`, and for UTF-8 in general. The decoders go one byte at a time through an existential, which is correct and slow.
2. `TextDecoderStream` and `TextEncoderStream` semantics, once the Streams package exists.
3. When a loader exists: run the document-level tests listed above against it.

Generated code: `Sources/TextEncoding/Generated/` is written by `script/generate-tables` (Ruby; run it as `rv run script/generate-tables`). Never edit those files by hand.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **The four Chinese encoder pages whose input is not in the subtest names were ported by evaluating them.** A throwaway Ruby script took each page's inline script (with `resources/ranges.js` for gb18030), replaced its `encode` with one that records its arguments, ran it with macOS's JavaScript for Automation, and wrote the fixture; the case counts match WPTSubtests'. Rejected: transcribing gb18030's 207 range cases by hand.
- **A page without a `.headers` file is encoded with its `<meta charset>`**, as the browser would, read the way the decode tests read it (`big5-encode-form-errors-pua.html` is the one).
- **ISO-2022-JP encode tests compare without a final escape to ASCII.** Upstream's `normalizeStr` in `iso2022jp-encoder.js` drops a trailing ESC ( B from both sides, because some pages' expectations have it and some strip it; the comparison here does the same for ISO-2022-JP. The error pages replace `normalizeStr`, but a character reference never ends in an escape, so it changes nothing there.
- **Encoder tests whose input is not in the name are ported to `Tests/Fixtures/WPTEncode/`**, one JSON file per upstream file, with the input as scalar values and the expectation percent-decoded to bytes (by a throwaway script, as with the other ported fixtures). They are left out of the name-driven run. `iso2022jp-encode-form-errors-stateful.html` also checks the submitted bytes decode back; its fixture says what to, under `decoded`.
- **The encoder's "restore" is a result, `bytesThenRestore`.** ISO-2022-JP's handler emits an escape sequence and asks for the same scalar value again; `StreamingEncoder` appends the bytes and hands the scalar value back until the handler settles. Rejected: the handler calling itself, which cannot return an escape and an error together (the jis0208 state escapes to ASCII before reporting an error).
- **The encode-form and encode-href tests take their cases from the subtests' names.** Upstream builds each subtest from a code point and its own reference encoder's output (`eucjpEncoder` and the like), and writes both into the name ("U+AC00 가 %B0%A1"). WPTSubtests already runs the file to count it, so the names come with the count: the expectations are upstream's, computed by upstream's code, and nothing is transcribed. The form or link is replaced by the "encode" hook, which both paths call; upstream compares the query percent-decoded, so comparing bytes is the same check. Rejected: porting the reference encoders (a second copy of the algorithm under test) and building the expectations from the index files alone (the index tests here already do that, and it would not be upstream's oracle).
- **Encoders mirror the decoders: one `ScalarEncoder` per encoding, a handler per item, and `StreamingEncoder` running it.** The "html" error mode is `encode or fail` in a loop that encodes "&#NNN;" after each error, which is what processing the queue with the reference prepended does. While the legacy multi-byte encoders landed one family per pull request, the ones not written yet used `PendingEncoder` (ASCII only), as the decoders once used `PendingDecoder`; it is gone now. A legacy multi-byte encoder finds pointers through `PointerIndex`, a dictionary built from the `CodePointIndex` on first use. Rejected: a linear search per scalar value (index gb18030 has 23,940 entries), and generating the reverse tables (twice the generated code for what a few milliseconds compute).
- **`StreamingEncoder` encodes with the output encoding.** The standard asserts that nobody asks for the encoder of replacement or UTF-16; every caller first gets the output encoding, which is UTF-8 for those. Doing that inside means a mistaken caller gets UTF-8 instead of a trap on web content.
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
