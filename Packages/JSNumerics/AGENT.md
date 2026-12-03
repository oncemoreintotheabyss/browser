# JSNumerics

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The numeric conversions of ECMA-262, as pure functions on `Double` and on UTF-16 code units, with no dependency on the JavaScript engine: Number to String (`Number::toString` in every radix, `toFixed`, `toExponential`, `toPrecision`), String to Number (`StringToNumber`, `parseFloat`, `parseInt`, numeric literal values for the lexer), and the integer conversions (`ToInt32` and its relatives).

Not here: anything that needs the engine's value type (`ToNumber` on a value, `ToPrimitive`, throwing errors), locale-aware formatting (`toLocaleString`), and BigInt, which is a later task for this package.

## Contract

Every public function is a free function named after the specification operation it implements, takes and returns plain Swift values, and has no state. Each is documented with its ECMA-262 section.

- A Number is a `Double`. A JavaScript String is passed in as its UTF-16 code units, `some Collection<UInt16>`, so `"12px".utf16` and `[UInt16]` both work and lone surrogates need no special case. Strings come back as `String`; they are always ASCII.
- Where the specification throws (a RangeError for a bad radix or digit count), the function either has a documented precondition the caller must check first, or returns `nil`. This package never throws.
- Integer conversions return the Swift integer type of that width (`toInt32` returns `Int32`); the engine converts back to a Number.

This package consumes nothing from other packages.

## Conformance

There is no standalone suite. test262 covers these algorithms through JavaScript that cannot run until the engine exists, so its concrete cases are ported into fixture files under `Tests/Fixtures/test262/`. Every fixture names the test262 commit, and every case the upstream file it came from.

- `script/bootstrap` fetches the pinned test262 commit to `Suites/test262`, for reading and for porting. The tests themselves read only `Tests/Fixtures/`.
- `script/port-test262` (Ruby) regenerates the fixtures that are ported mechanically. It reads test262 files as text and never executes them. Fixtures it does not write are ported by hand and say so in their `description`.
- Numbers in fixtures are JavaScript source text (`"-0"`, `"NaN"`, `"1e+21"`) and are read with Swift's `Double(String)`, never with the code under test.
- Property tests cover what fixtures cannot: they compare each algorithm against an independent formulation over many random doubles, from a seeded generator so failures reproduce.

Run everything with `script/test`. Once the engine can run test262 directly, these fixtures become redundant and the ratchet moves there.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **Fixtures are ported by a Ruby script that reads test262 as text.** Rejected: running the test262 files in Node with the functions under test instrumented, which would port more cases with less code, because it executes downloaded files and makes the fixtures depend on V8's behavior rather than on what the tests assert. Rejected: a JavaScript parser dependency for the port script; the patterns ported are single-line assertions and a string scan is enough.
- **test262 is fetched in `script/bootstrap` although the tests do not read it.** It costs CI a sparse fetch of a few folders, and it keeps the pinned commit in one executable place next to the fixtures that cite it.
- **Fixture files are JSON, one object per case, each case naming its upstream file.** Rejected: one fixture per upstream file, which would be several hundred tiny files for the radix tests alone. Numbers are strings because JSON has no NaN, infinities or negative zero.
- **`toLength` and `toIndex` return `Int`, and `toIndex` returns `nil` for the RangeError case.** Their results are always within 0...2^53 - 1, and callers use them as lengths and offsets. `toIntegerOrInfinity` returns `Double` because it can return an infinity.
- **Integer conversions return Swift's fixed-width integers and are spelled like them (`toUInt32`, not `toUint32`).** The specification's `Uint` is not an initialism, and matching the return type's spelling reads better at the call site. Doc comments carry the specification's spelling.
- **The fixed-size conversions take the floating-point remainder modulo 2^32, then truncate the bits.** `truncatingRemainder` is exact, so there is one code path for every magnitude. Rejected: converting through `Int64` with a separate path for values beyond 2^63.
- **Free functions named after the specification's operations.** Rejected: extensions on `Double` (they would add JavaScript semantics to every `Double` in a client module), and a namespace enum (it would have to be called `JSNumerics`, which shadows the module name and breaks qualified lookups).
- **Strings are taken as UTF-16 code units, not `String`.** The engine's string type is not designed yet, JavaScript strings may hold lone surrogates that `String` cannot, and `String.utf16` already is such a collection.
