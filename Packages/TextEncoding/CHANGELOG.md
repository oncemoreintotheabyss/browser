# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added `Encoding.sniffBOM(_:)`, the standard's BOM sniff.
- Added `Encoding.init?(label:)` with every label in the standard, generated from `encodings.json` by `script/generate-tables`.
- Added `Encoding`, one case per encoding in the WHATWG Encoding Standard, with `name` and `outputEncoding`.
- Generated the TextEncoding package.
