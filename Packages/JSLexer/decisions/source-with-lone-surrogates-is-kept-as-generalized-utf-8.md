# Source with lone surrogates is kept as generalized UTF-8

`eval` and the `Function` constructor parse a string's code points, which may be lone surrogates, so `JSLexer(codeUnits:sourceType:)` takes UTF-16 code units.
It encodes them as generalized UTF-8 (WTF-8): a lone surrogate gets the three bytes UTF-8's pattern gives its code point, and everything else is ordinary UTF-8.
The scanner stays a byte scanner, every token's offsets are still byte offsets, and source from a `String` is unchanged.
Rejected: scanning UTF-16 code units directly, which would change every scanning function and every offset the parser and compiler read.
