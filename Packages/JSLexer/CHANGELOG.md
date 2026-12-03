# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added fixture tests: source files in `Tests/Fixtures/` with expected token listings.
- Added white space, line terminators, comments (single-line, multi-line, hashbang, HTML-like), and punctuators.
- Added the public contract: `JSLexer`, `JSLexicalGoal`, `JSSourceType`, `JSToken`, `JSTokenKind` and its value types, `JSLexicalError`.
- Pinned test262 in `script/bootstrap`.
- Generated the JSLexer package.
