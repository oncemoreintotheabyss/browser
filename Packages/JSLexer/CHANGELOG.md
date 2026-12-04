# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- The test262 ratchets write their counts for the repo's conformance report.
- Added `using` to `JSKeyword` as a contextual keyword.
- Added test262 conformance: positive tests must tokenize, negative lexical tests must be rejected, each with expected-failures lists that can only shrink.
- Added regular expression literals, scanned only under the goal symbols that allow them.
- Added template literals: head, middle, tail, and no-substitution pieces with cooked and raw values.
- Added string literals with every escape sequence, line continuations, and legacy octal escapes.
- Added numeric literals: decimal, hexadecimal, octal, binary, numeric separators, BigInt, legacy octal, and non-octal decimal.
- Added identifier names, keywords, `\u` escapes in names, and private identifiers.
- Added fixture tests: source files in `Tests/Fixtures/` with expected token listings.
- Added white space, line terminators, comments (single-line, multi-line, hashbang, HTML-like), and punctuators.
- Added the public contract: `JSLexer`, `JSLexicalGoal`, `JSSourceType`, `JSToken`, `JSTokenKind` and its value types, `JSLexicalError`.
- Pinned test262 in `script/bootstrap`.
- Generated the JSLexer package.
