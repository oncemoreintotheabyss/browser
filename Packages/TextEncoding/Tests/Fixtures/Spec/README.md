# Encoding Standard data files

Copied unmodified from the WHATWG Encoding Standard, <https://encoding.spec.whatwg.org/>, retrieved 2026-12-03 (`index-iso-2022-jp-katakana.txt` on 2026-12-11).

| File | Source |
| --- | --- |
| `encodings.json` | <https://encoding.spec.whatwg.org/encodings.json> |
| `index-<name>.txt` | `https://encoding.spec.whatwg.org/index-<name>.txt` |

Each index file carries its own `Identifier` and `Date` in its header; if the identifier upstream differs, the index has changed.

They are the input of `script/generate-tables` and the oracle the tests compare the generated tables against.
