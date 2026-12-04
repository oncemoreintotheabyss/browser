# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added the pattern parser: `JSRegExpPattern(source:flags:)` parses a pattern in every mode (no flags, `u`, `v`, and Annex B's grammar without `u` or `v`) into a tree of `JSRegExpNode`s, with every early error, modifiers (`(?i:...)`), and duplicate group names in different alternatives.
- Added `JSRegExpFlags(source:)`, which reads and checks flags.
- Added `script/generate-unicode-data`, which writes the Unicode data ICU does not expose: property value aliases, Script_Extensions, and the emoji sequences of the properties of strings.
- Generated the JSRegExp package.
