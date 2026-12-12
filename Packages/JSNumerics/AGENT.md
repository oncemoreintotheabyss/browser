# JSNumerics

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The numeric conversions of ECMA-262, as pure functions on `Double` and on UTF-16 code units, with no dependency on the JavaScript engine: Number to String (`Number::toString` in every radix, `toFixed`, `toExponential`, `toPrecision`), String to Number (`StringToNumber`, `parseFloat`, `parseInt`, numeric literal values for the lexer), and the integer conversions (`ToInt32` and its relatives). Also the BigInt type's values and operations: `BigInteger`, an integer of any size, and its conversions to and from Strings and Numbers.

Not here: anything that needs the engine's value type (`ToNumber` on a value, `ToPrimitive`, throwing errors) and locale-aware formatting (`toLocaleString`).

## Contract

Every public function is a free function named after the specification operation it implements, takes and returns plain Swift values, and has no state. Each is documented with its ECMA-262 section.

- A Number is a `Double`. A JavaScript String is passed in as its UTF-16 code units, `some Collection<UInt16>`, so `"12px".utf16` and `[UInt16]` both work and lone surrogates need no special case. Strings come back as `String`; they are always ASCII.
- Where the specification throws (a RangeError for a bad radix or digit count), the function either has a documented precondition the caller must check first, or returns `nil`. This package never throws.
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

A BigInt is a `BigInteger`: `Hashable` by value, `Comparable`, made from an `Int` or by the functions above. Its operations are the BigInt type's (ECMA-262 section 6.1.6.2) as operators and methods: unary `-`, `+`, `-`, `~`, `&`, `|`, `^`, and `<` never fail; `multiplied(by:)`, `raised(to:)`, `shiftedLeft(by:)`, and `shiftedRight(by:)` return `nil` for a RangeError; `quotientAndRemainder(dividingBy:)` requires a divisor that is not zero. `intValue` and `magnitudeBitWidth` help the engine with ToIndex-like checks.

This package consumes nothing from other packages.

## Conformance

There is no standalone suite. test262 covers these algorithms through JavaScript that cannot run until the engine exists, so its concrete cases are ported into fixture files under `Tests/Fixtures/test262/`. Every fixture names the test262 commit, and every case the upstream file it came from.

- `script/bootstrap` fetches the pinned test262 commit to `Suites/test262`, for reading and for porting. The tests themselves read only `Tests/Fixtures/`.
- `script/port-test262` (Ruby) regenerates the fixtures that are ported mechanically. It reads test262 files as text and never executes them. Fixtures it does not write are ported by hand and say so in their `description`.
- Numbers in fixtures are JavaScript source text (`"-0"`, `"NaN"`, `"1e+21"`) and are read with Swift's `Double(String)`, never with the code under test.
- Property tests cover what fixtures cannot: they compare each algorithm against an independent formulation over many random doubles, from a seeded generator so failures reproduce.

Run everything with `script/test`. Once the engine can run test262 directly, these fixtures become redundant and the ratchet moves there.

## What Swift already provides

Measured on Swift 6.4.2 before writing any algorithm. The property tests keep measuring it on every run.

### `Double.description`

Its digits are the shortest that round-trip, and the closest to the true value among those: exactly the `s` of Number::toString step 5 with the tie-breaking of Note 2. Only the notation differs.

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

Correctly rounded for any number of digits: the classic hard cases (`2.2250738585072011e-308`, `9007199254740993` and the same with a `1` in the 38th decimal place, the 309-digit halfway point below `2^1024`, 5000-digit inputs) all round the right way, and out-of-range exponents saturate to infinity or zero. Its grammar is not ECMAScript's:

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

Newest first. What was chosen, what was rejected, and why.

- **A BigInt is at most 2^20 bits wide.** Multiplication, exponentiation, a left shift, and `asUintN` of a negative value return `nil` (the engine's RangeError) rather than make a wider value. The specification lets an implementation throw when it cannot make a BigInt; the limit is far below what memory allows (V8's is 2^30) because arithmetic is schoolbook, quadratic in the width, and a debug build squaring two 2^19-bit values already takes seconds. Raise it when Karatsuba multiplication is here. Addition and subtraction grow one bit at a time and are not checked.
- **BigInt operations are operators and methods on `BigInteger`, not free functions.** Arithmetic reads as arithmetic in the engine, and `BigInt::add` as a function would only wrap `+`. The conversions, which have names of their own in the specification, stay free functions like the rest of this package. `BigInteger` is a sign and a `BigNatural` magnitude, the big-natural type the formatting functions already used, extended with multiplication, Knuth's long division, and shifts. Rejected: a third-party big integer, which needs an issue and would still need the two's complement bitwise semantics written here; and two's complement storage, which makes every arithmetic operation pay for what only the bitwise ones need.
- **`snapToInteger` requires both bounds and returns `Int?`.** The specification's bounds are optional, but an unbounded integral Number may not fit an `Int`, and the only caller in scope (the radix of `Number.prototype.toString`) has bounds. `numberToString` itself takes the radix as an `Int` with a precondition, being the abstract operation, which is only ever called with a valid radix.
- **Radix digits are the shortest that identify the Number, exactly as the specification now defines them, by the Burger and Dybvig free-format algorithm in exact arithmetic.** Number::toString used to leave other radixes implementation-defined; the current text gives one definition for every radix (shortest digits, zero padded), so one generic algorithm implements it. Rejected: V8's approach of peeling digits off the fraction in `Double` arithmetic until the remainder is below half an ulp, which is faster but accumulates error and is not what the specification says. Engines differ here today, so outputs for fractions in radixes that are not a power of two may differ from V8 or JavaScriptCore in the last digits, and integers above 2^53 are zero padded rather than exact. The generic algorithm is checked against `Double.description` in radix 10, where both implement the same definition.
- **Integers below 2^53 skip digit generation in radixes other than 10.** They are their own shortest digits, so `String(_:radix:)` writes them directly; `(255).toString(16)` and `id.toString(36)` are the common calls. The generic path is still tested on the same integers.
- **Radix 10 keeps using `Double.description`.** The generic algorithm gives the same digits (the tests compare them), but needs big-number arithmetic for every call, and radix 10 is by far the hot path.
- **`toFixed`, `toExponential` and `toPrecision` round the exact decimal expansion of the Number.** The specification defines them on the mathematical value, so the Number is expanded exactly with big-natural arithmetic (`ExactDecimal`, at most 767 digits) and rounded half up by looking at one digit. Rejected: `String(format:)`, which needs Foundation, rounds ties to even instead of up, and writes exponents differently; it is used in the tests as an independent check everywhere except on ties. Rejected: a fast path through shortest digits, which gives wrong answers when the cut falls inside the shortest digits' rounding error (`(1.005).toFixed(2)`).
- **The three formatting functions take their digit count as a `Double` and return `nil` for a RangeError.** The count is the argument after ToNumber (`nil` for `undefined` where that differs from 0); truncation, the range check, and the order of that check relative to the NaN and infinity cases all happen here, because the three methods order them differently and that order is observable.
- **`numericLiteralValue` validates the whole literal and reports the legacy forms.** It takes the literal's full source text and returns `nil` unless that text is exactly one NumericLiteral for a Number, so the lexer needs no second copy of the separator and leading-zero rules; `isLegacy` tells it when strict mode must reject the literal. Rejected: trusting the lexer and only computing a value, because the two would then have to agree on a grammar with several easy-to-miss corners (`08.5` is a literal, `07.5` and `0_8` are not). BigInt literals return `nil`: the lexer already has their digits and radix, and `bigIntLiteralValue` takes those.
- **`parseInt` is exact in every radix.** The specification lets an implementation drop decimal digits after the 20th and approximate any radix that is not a power of two; the digits are instead accumulated in a small big-natural type and rounded once. Work stays bounded because accumulation stops as soon as the value passes 2^1024, where the answer is Infinity whatever follows. Rejected: accumulating in a `Double`, which is what the allowance is for and which gives results that differ between engines.
- **`parseInt` takes its radix as an `Int32`, 0 meaning absent.** That is the value the specification has in hand after `ToInt32(radix)`, so the engine calls `parseInt(codeUnits, radix: toInt32(number))` and every radix rule lives here. `parseFloat` and `parseInt` start after the `ToString` step.
- **Fixture cases may expect "the same as another call" (`sameAs`).** Many test262 assertions compare two calls (`parseInt("0X6") === parseInt("6", 16)`) and porting them as written keeps the fixture faithful to upstream. Loop-driven upstream tests are rewritten as loops in the Swift tests, each naming its upstream file.
- **Non-decimal integers are rounded by keeping 64 leading bits and a sticky bit.** One pass, no big integers, and correct for any number of digits, where accumulating into a `Double` digit by digit rounds more than once. It is checked against Swift's hexadecimal float parser on random digit strings.
- **Decimal values are rounded by `Double(String)`, applied to text rebuilt from the recognized digits.** It was measured to be correctly rounded (see above), which is the best RoundMVResult permits. Rejected: passing the input through after validating it, because the two grammars differ in ways that are easy to miss (a NUL ends Swift's parse). Rejected: writing Eisel-Lemire or a big-decimal fallback, since the standard library already has one. The cost is one small allocation per conversion; a fast path for short integers can come later if a profile asks for it.
- **`stringToNumber` takes a `BidirectionalCollection`.** It has to trim white space from the end. `parseFloat` and `parseInt` only read forward and take any `Collection`.

- **Shortest decimal digits come from `Double.description`.** It was measured to give the digits the specification asks for (see above), it is fast, and it is maintained by the Swift project. Rejected: porting Ryu, Grisu or Schubfach, which would be several hundred lines and a table of constants to get the same digits. The tests check on random doubles that the digits round-trip and that no shorter digits do.

- **Fixtures are ported by a Ruby script that reads test262 as text.** Rejected: running the test262 files in Node with the functions under test instrumented, which would port more cases with less code, because it executes downloaded files and makes the fixtures depend on V8's behavior rather than on what the tests assert. Rejected: a JavaScript parser dependency for the port script; the patterns ported are single-line assertions and a string scan is enough.
- **test262 is fetched in `script/bootstrap` although the tests do not read it.** It costs CI a sparse fetch of a few folders, and it keeps the pinned commit in one executable place next to the fixtures that cite it.
- **Fixture files are JSON, one object per case, each case naming its upstream file.** Rejected: one fixture per upstream file, which would be several hundred tiny files for the radix tests alone. Numbers are strings because JSON has no NaN, infinities or negative zero.
- **`toLength` and `toIndex` return `Int`, and `toIndex` returns `nil` for the RangeError case.** Their results are always within 0...2^53 - 1, and callers use them as lengths and offsets. `toIntegerOrInfinity` returns `Double` because it can return an infinity.
- **Integer conversions return Swift's fixed-width integers and are spelled like them (`toUInt32`, not `toUint32`).** The specification's `Uint` is not an initialism, and matching the return type's spelling reads better at the call site. Doc comments carry the specification's spelling.
- **The fixed-size conversions take the floating-point remainder modulo 2^32, then truncate the bits.** `truncatingRemainder` is exact, so there is one code path for every magnitude. Rejected: converting through `Int64` with a separate path for values beyond 2^63.
- **Free functions named after the specification's operations.** Rejected: extensions on `Double` (they would add JavaScript semantics to every `Double` in a client module), and a namespace enum (it would have to be called `JSNumerics`, which shadows the module name and breaks qualified lookups).
- **Strings are taken as UTF-16 code units, not `String`.** The engine's string type is not designed yet, JavaScript strings may hold lone surrogates that `String` cannot, and `String.utf16` already is such a collection.
