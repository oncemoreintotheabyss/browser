# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- The generated test262 tests write their counts, one result per directory, for the repo's conformance report.
- Added test262 conformance: the generated property escape and class set tests run from the suite, and `script/port-test262` ports the literal `exec`, `test`, and SyntaxError cases of `built-ins/RegExp` into fixtures, with a ratchet. `script/test` now runs a release build.
- Added the matcher: `JSRegExpMatcher` matches UTF-16 code units with the semantics of ECMA-262 22.2.2 (captures, named groups, lookarounds, backreferences, case folding, Unicode properties from ICU, class sets with strings, modifiers, `g` and `y` start positions), returns captures as code unit ranges, and stops at an embedder's step limit.
- Added the pattern parser: `JSRegExpPattern(source:flags:)` parses a pattern in every mode (no flags, `u`, `v`, and Annex B's grammar without `u` or `v`) into a tree of `JSRegExpNode`s, with every early error, modifiers (`(?i:...)`), and duplicate group names in different alternatives.
- Added `JSRegExpFlags(source:)`, which reads and checks flags.
- Added `script/generate-unicode-data`, which writes the Unicode data ICU does not expose: property value aliases, Script_Extensions, and the emoji sequences of the properties of strings.
- Generated the JSRegExp package.
