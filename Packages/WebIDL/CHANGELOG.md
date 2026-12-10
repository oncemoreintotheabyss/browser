# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Reported upstream totals for the webidl2.js corpora and web-platform-tests' interfaces.
- The parse and webidl2.js ratchets report to the repo's conformance report.
- Added `IDLWriter.writeFlattened(_:in:)`, which writes a merged interface with everything it inherits and includes, and the flattened `Node` and `Element` of WPT's `interfaces/` as fixtures.
- Added validation of the merged model against the specification's rules (types, unions and distinguishability, overloads, members, dictionaries, declarations, constants, stringifiers, special operations, [Exposed] and [Global], extended attributes), reporting every error, and the WPT `interfaces/` validation ratchet.
- Added `IDLModel`, which merges fragments: partial definitions into their definitions and included mixins into their interfaces, keeping where each member came from.
- Added the conformance ratchets: web-platform-tests' `interfaces/` (360 of 362 files parse) and webidl2.js's valid and invalid corpora.
- Added `IDLWriter`, which writes definitions back as IDL text.
- Added `IDLParser`, which parses the Web IDL grammar into a `Sendable`, `Codable` model of definitions, members, types and extended attributes, with source locations and recovery after syntax errors.
- Added `Lexer`, which splits IDL source into the grammar's terminal symbols.
- Generated the WebIDL package.
