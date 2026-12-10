# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Reported upstream totals for css-tokenizer-tests and css-parsing-tests, counting the unrun rule and declaration files.
- Added CSSStylesheetDecoding, CSS Syntax's decode of a stylesheet's bytes with its fallback encoding.
- The tokenizer and parser ratchets write their counts, per upstream folder or file, for the repo's conformance report.
- Changed `CSSAnPlusB(_:)` to clamp A and B to the 32-bit signed integer range instead of rejecting integers out of range.
- Added `CSSSerialization.anPlusB(_:)`, "serialize an `<an+b>` value".
- Made `CSSComponentValue.tokenKind` and `isWhitespace` public, for grammars matched against component values.
- Added `CSSSerialization`, the CSSOM's "serialize an identifier" and "serialize a string".
- Added `CSSAnPlusB`, the An+B notation of `:nth-child()`, matched from component values.
- Added the parser entry points for stylesheets, rules, and declarations, with nesting, and the result types `CSSRule`, `CSSAtRule`, `CSSQualifiedRule`, and `CSSDeclaration`.
- Added `CSSSyntaxParser` with the entry points that parse component values, and the result types `CSSComponentValue`, `CSSFunction`, and `CSSSimpleBlock`.
- Added the css-parsing-tests suite and a ratchet over its component value files.
- Made the tokenizer about twice as fast by reading names, strings, whitespace, and comments as runs of bytes.
- Added the corpus's `tests-community` folder, whole stylesheets of well-known projects, to the conformance ratchet.
- Added `CSSParseError` and `CSSTokenizer.parseErrors`, recording every parse error the tokenizer meets.
- Added unicode-range tokens, produced when `nextToken(unicodeRangesAllowed:)` is asked to allow them.
- Changed the `url(` function token to leave all following whitespace to the whitespace token.
- Added number, percentage, and dimension tokens.
- Added ident, function, at-keyword, hash, url, and bad-url tokens.
- Added string and bad-string tokens, and escapes.
- Added `CSSTokenizer` with input preprocessing, comments, whitespace, punctuation, CDO, CDC, and delimiter tokens.
- Added the public token types `CSSToken`, `CSSToken.Kind`, and `CSSNumericValue`.
- Added the css-tokenizer-tests conformance corpus and its ratchet.
- Generated the CSSParser package.
