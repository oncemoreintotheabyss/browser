# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added the conformance ratchets: web-platform-tests' `interfaces/` (360 of 362 files parse) and webidl2.js's valid and invalid corpora.
- Added `IDLWriter`, which writes definitions back as IDL text.
- Added `IDLParser`, which parses the Web IDL grammar into a `Sendable`, `Codable` model of definitions, members, types and extended attributes, with source locations and recovery after syntax errors.
- Added `Lexer`, which splits IDL source into the grammar's terminal symbols.
- Generated the WebIDL package.
