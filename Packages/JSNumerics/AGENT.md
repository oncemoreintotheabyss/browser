# JSNumerics

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The numeric conversions of ECMA-262, as pure functions on `Double` and on UTF-16 code units, with no dependency on the JavaScript engine: Number to String (`Number::toString` in every radix, `toFixed`, `toExponential`, `toPrecision`), String to Number (`StringToNumber`, `parseFloat`, `parseInt`, numeric literal values for the lexer), and the integer conversions (`ToInt32` and its relatives).
Also the BigInt type's values and operations: `BigInteger`, an integer of any size, and its conversions to and from Strings and Numbers.

Not here: anything that needs the engine's value type (`ToNumber` on a value, `ToPrimitive`, throwing errors) and locale-aware formatting (`toLocaleString`).

## Contract

Every public function is a free function named after the specification operation it implements, takes and returns plain Swift values, and has no state.
Each is documented with its ECMA-262 section.

- A Number is a `Double`.
  A JavaScript String is passed in as its UTF-16 code units, `some Collection<UInt16>`, so `"12px".utf16` and `[UInt16]` both work and lone surrogates need no special case.
  Strings come back as `String`; they are always ASCII.
- Where the specification throws (a RangeError for a bad radix or digit count), the function either has a documented precondition the caller must check first, or returns `nil`.
  This package never throws.
- Integer conversions return the Swift integer type of that width (`toInt32` returns `Int32`); the engine converts back to a Number.

The public API, one file per function in `Sources/JSNumerics/`:

| Function | Specification |
|---|---|
| `bigIntAsIntN(bits:_:)`, `bigIntAsUIntN(bits:_:)` | BigInt.asIntN, BigInt.asUintN after their conversions |
| `bigIntLiteralValue(_:radix:)` | MV of a BigIntLiteral's digits |
| `bigIntToNumber(_:)` | 𝔽(ℝ(x)) for a BigInt |
| `bigIntToString(_:radix:)` | BigInt::toString |
| `canonicalNumericIndexString(_:)` | CanonicalNumericIndexString |
| `compareBigIntToNumber(_:_:)` | IsLessThan and IsLooselyEqual between a BigInt and a Number |
| `numberToExponential(_:fractionDigits:)` | Number.prototype.toExponential |
| `numberToFixed(_:fractionDigits:)` | Number.prototype.toFixed |
| `numberToPrecision(_:precision:)` | Number.prototype.toPrecision |
| `numberToString(_:radix:)` | Number::toString |
| `numberToBigInt(_:)` | NumberToBigInt |
| `numericLiteralValue(_:)` | NumericValue of a NumericLiteral |
| `parseFloat(_:)` | parseFloat |
| `parseInt(_:radix:)` | parseInt |
| `snapToInteger(_:_:minimum:maximum:)` | SnapToInteger |
| `stringToBigInt(_:)` | StringToBigInt |
| `stringToNumber(_:)` | StringToNumber |
| `toAbsoluteIndex(_:length:)` | ToAbsoluteIndex |
| `toClampedIndex(_:length:)` | ToClampedIndex |
| `toIndex(_:)` | ToIndex |
| `toInt8(_:)`, `toInt16(_:)`, `toInt32(_:)` | ToInt8, ToInt16, ToInt32 |
| `toIntegerOrInfinity(_:)` | ToIntegerOrInfinity |
| `toLength(_:)` | ToLength |
| `toUInt8(_:)`, `toUInt16(_:)`, `toUInt32(_:)` | ToUint8, ToUint16, ToUint32 |
| `toUInt8Clamp(_:)` | ToUint8Clamp |

A BigInt is a `BigInteger`: `Hashable` by value, `Comparable`, made from an `Int` or by the functions above.
Its operations are the BigInt type's (ECMA-262 section 6.1.6.2) as operators and methods: unary `-`, `+`, `-`, `~`, `&`, `|`, `^`, and `<` never fail; `multiplied(by:)`, `raised(to:)`, `shiftedLeft(by:)`, and `shiftedRight(by:)` return `nil` for a RangeError; `quotientAndRemainder(dividingBy:)` requires a divisor that is not zero.
`intValue` and `magnitudeBitWidth` help the engine with ToIndex-like checks.

This package consumes nothing from other packages.

## Conformance

There is no standalone suite. test262 covers these algorithms through JavaScript that cannot run until the engine exists, so its concrete cases are ported into fixture files under `Tests/Fixtures/test262/`.
Every fixture names the test262 commit, and every case the upstream file it came from.

- `script/bootstrap` fetches the pinned test262 commit to `Suites/test262`, for reading and for porting.
  The tests themselves read only `Tests/Fixtures/`.
- `script/port-test262` (Ruby) regenerates the fixtures that are ported mechanically.
  It reads test262 files as text and never executes them.
  Fixtures it does not write are ported by hand and say so in their `description`.
- Numbers in fixtures are JavaScript source text (`"-0"`, `"NaN"`, `"1e+21"`) and are read with Swift's `Double(String)`, never with the code under test.
- Property tests cover what fixtures cannot: they compare each algorithm against an independent formulation over many random doubles, from a seeded generator so failures reproduce.

Run everything with `script/test`.
Once the engine can run test262 directly, these fixtures become redundant and the ratchet moves there.

## What Swift already provides

Measured on Swift 6.4.2 before writing any algorithm.
The property tests keep measuring it on every run.

### `Double.description`

Its digits are the shortest that round-trip, and the closest to the true value among those: exactly the `s` of Number::toString step 5 with the tie-breaking of Note 2.
Only the notation differs.

| Value | `description` | ECMAScript |
|---|---|---|
| 1 | `1.0` | `1` |
| -0 | `-0.0` | `0` |
| 1e-6 | `1e-06` | `0.000001` |
| 1e-7 | `1e-07` | `1e-7` |
| 2^53 | `9007199254740992.0` | `9007199254740992` |
| 2^53 + 2 | `9.007199254740994e+15` | `9007199254740994` |
| 1e20 | `1e+20` | `100000000000000000000` |
| 1e21 | `1e+21` | `1e+21` |
| NaN | `nan` | `NaN` |
| Infinity | `inf` | `Infinity` |

So `shortestDecimalDigits(of:)` reads the digits and the position of the point back out of `description`, and this package does the notation.

### `Double(String)`

Correctly rounded for any number of digits: the classic hard cases (`2.2250738585072011e-308`, `9007199254740993` and the same with a `1` in the 38th decimal place, the 309-digit halfway point below `2^1024`, 5000-digit inputs) all round the right way, and out-of-range exponents saturate to infinity or zero.
Its grammar is not ECMAScript's:

| Input | `Double(String)` | StringToNumber |
|---|---|---|
| `" 1"`, `"1 "` | `nil` | 1 |
| `""` | `nil` | 0 |
| `"0X10"`, `"0b11"`, `"0o7"` | `nil` | 16, 3, 7 |
| `"0x1p3"` | 8 | NaN |
| `"inf"`, `"infinity"`, `"INF"` | infinity | NaN |
| `"nan"`, `"nan(0x1)"` | NaN with payload | NaN |
| `"1\u{0}"` | 1 (stops at the NUL) | NaN |
| `"1."`, `".5"`, `"+1"`, `"1e5"`, `"Infinity"` | same | same |

So this package recognizes the grammar itself and hands `Double(String)` only text rebuilt from the digits it recognized, never the caller's input.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
