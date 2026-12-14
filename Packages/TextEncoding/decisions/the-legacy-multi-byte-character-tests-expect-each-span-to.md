# The legacy multi-byte character tests expect each span to decode to its `data-cp`

Upstream compares a span's text with the output of a JavaScript reference decoder run on `data-bytes`.
Porting those decoders would test this package's decoders against a second copy of the same algorithm; `data-cp` is the code point the bytes were encoded from, so it is an independent oracle.
Where the standard's encoder maps a code point to bytes that decode to a different one (U+00A5 to 0x5C in the Japanese encodings, for example), the folder's manifest lists it under `encoderMappings`.
Test names are `U+<data-cp> <data-bytes>`, shorter than upstream's.
