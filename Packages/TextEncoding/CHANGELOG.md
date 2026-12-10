# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- The wpt encoding conformance row now counts the whole encoding directory, the encoders' tests included.
- The conformance ratchet writes its counts, one result per upstream file, for the repo's conformance report. Its per-case `ConformanceResult` is now `ConformanceCaseResult`.
- Ported web-platform-tests' `textdecoder-mistakes.any.js`, a collection of bugs found in other implementations.
- Added the EUC-JP, ISO-2022-JP, and Shift_JIS decoders, with index jis0208 and index jis0212 generated from the standard's index files. Every encoding in the standard now has its decoder.
- Added the EUC-KR decoder, with index EUC-KR generated from the standard's index file.
- Added the Big5 decoder, with index Big5 generated from the standard's index file.
- Added the gb18030 decoder, which GBK shares, with index gb18030 and index gb18030 ranges generated from the standard's index files.
- Added the 28 legacy single-byte encodings (IBM866, ISO-8859-2 to -16, KOI8-R, KOI8-U, macintosh, windows-874, windows-1250 to -1258, x-mac-cyrillic), with indexes generated from the standard's index files.
- Added the UTF-16BE/LE, replacement, and x-user-defined decoders.
- Added the conformance ratchet and the first web-platform-tests ports (labels, fatal flag, byte order marks, end-of-queue, streaming).
- Added `TextDecoder`, the semantics of the JavaScript object: `fatal`, `ignoreBOM`, and `stream`.
- Added the hooks `Encoding.decode(_:)`, `utf8Decode(_:)`, `utf8DecodeWithoutBOM(_:)`, `utf8DecodeWithoutBOMOrFail(_:)`, and `utf8Encode(_:)`.
- Added `StreamingDecoder` with replacement and fatal error modes, and the UTF-8 decoder. Every other encoding decodes to U+FFFD until its decoder lands.
- Added `Encoding.sniffBOM(_:)`, the standard's BOM sniff.
- Added `Encoding.init?(label:)` with every label in the standard, generated from `encodings.json` by `script/generate-tables`.
- Added `Encoding`, one case per encoding in the WHATWG Encoding Standard, with `name` and `outputEncoding`.
- Generated the TextEncoding package.
