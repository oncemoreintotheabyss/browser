# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added `numberToString`: Number::toString with radix 10, built on the shortest digits of `Double.description`.

- Added `script/port-test262`, which ports test262 cases into fixtures under `Tests/Fixtures/test262/`.
- Added the integer conversions on `Double`: `toIntegerOrInfinity`, `toInt32`, `toUInt32`, `toInt16`, `toUInt16`, `toInt8`, `toUInt8`, `toUInt8Clamp`, `toLength`, `toIndex`.
- Generated the JSNumerics package.
