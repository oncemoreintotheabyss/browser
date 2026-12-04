# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added `canonicalNumericIndexString`, `toAbsoluteIndex` and `toClampedIndex`.

- `numberToString` writes integers below 2^53 directly in radixes other than 10, without big-number arithmetic.

- Added `snapToInteger`, which Number.prototype.toString uses to read its radix.
- Added a `radix` parameter to `numberToString`: the shortest digits in any radix from 2 to 36, fractions included.

- Added `numberToFixed`, `numberToExponential` and `numberToPrecision`, which round the exact decimal expansion of the Number.

- Added `numericLiteralValue` for the lexer: decimal, binary, octal, hexadecimal and legacy literals, with numeric separators.

- Added `parseInt`, exact in every radix from 2 to 36 for any number of digits.
- Added `parseFloat`.

- Added `stringToNumber`: StringToNumber and the StringNumericLiteral grammar, correctly rounded for decimal, binary, octal and hexadecimal input of any length.

- Added `numberToString`: Number::toString with radix 10, built on the shortest digits of `Double.description`.

- Added `script/port-test262`, which ports test262 cases into fixtures under `Tests/Fixtures/test262/`.
- Added the integer conversions on `Double`: `toIntegerOrInfinity`, `toInt32`, `toUInt32`, `toInt16`, `toUInt16`, `toInt8`, `toUInt8`, `toUInt8Clamp`, `toLength`, `toIndex`.
- Generated the JSNumerics package.
