# JSInterpreter

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

JSInterpreter runs `JSBytecode` code over a `JSHeap`: the run loop, frames and calls, exceptions and unwinding, safepoints, inline caches, realms with a minimal set of intrinsics, the global environment, and the abstract operations the bytecode needs (ToPrimitive, ToNumber, ToString through JSNumerics, ToPropertyKey, ToObject, the comparison and equality algorithms, OrdinaryHasInstance, GetValue and PutValue, Call and Construct, GetIterator and its relatives).

The built-in library is J-4 (issue 272), arriving one family per pull request. What exists:

- `Boolean`, `Number` (every constant, `isFinite`, `isInteger`, `isNaN`, `isSafeInteger`, and the prototype's `toExponential`, `toFixed`, `toLocaleString`, `toPrecision`, `toString`, `valueOf` through JSNumerics), `parseFloat`, `parseInt`.
- `Symbol` with all thirteen well-known symbols, `Symbol.for` and `keyFor`, and the prototype's `description`, `toString`, `valueOf`, and @@toPrimitive.
- `String` (`fromCharCode`, `fromCodePoint`, `raw`) and String objects; the prototype's `at`, `charAt`, `charCodeAt`, `codePointAt`, `concat`, `endsWith`, `includes`, `indexOf`, `isWellFormed`, `lastIndexOf`, `localeCompare`, `normalize`, `padEnd`, `padStart`, `repeat`, `replace`, `replaceAll`, `slice`, `split`, `startsWith`, `substring`, the four case conversions, `toString`, `toWellFormed`, `trim`, `trimEnd`, `trimStart` (and Annex B's `trimLeft` and `trimRight`), `valueOf`, and @@iterator with String Iterators. `match`, `matchAll`, `replace`, `replaceAll`, `search`, and `split` defer to a pattern's symbol methods.
- `RegExp` on JSRegExp's matcher: the constructor, `RegExp.escape`, @@species, regular expression literals, every accessor and method of RegExp.prototype (`exec`, `test`, `toString`, the flags, `source`, @@match, @@matchAll, @@replace, @@search, @@split), match indices (`d`), named groups, and RegExp String Iterators. Annex B's `compile` and legacy static properties are not here.
- `Error`, the six NativeErrors, and `AggregateError`, with [[ErrorData]], `message`, `cause`, `Error.isError`, and `Error.prototype.toString`.
- `Object` with every function of ECMA-262 section 20.1.2, and `Object.prototype` with `hasOwnProperty`, `isPrototypeOf`, `propertyIsEnumerable`, `toLocaleString`, `toString` with the built-in tags, `valueOf`, and Annex B's `__proto__`, `__defineGetter__`, `__defineSetter__`, `__lookupGetter__`, and `__lookupSetter__`.
- `Reflect`, all thirteen functions.
- `Function` (CreateDynamicFunction for normal functions) and `Function.prototype` (`apply`, `bind`, `call`, `toString`, @@hasInstance, and the restricted `caller` and `arguments`).
- `Array` with `from`, `isArray`, `of`, @@species, every method of Array.prototype in ECMA-262 section 23.1.3 (ArraySpeciesCreate where the specification uses it), @@unscopables, and Array Iterators with internal slots.
- `Date` with [[DateValue]], `now`, `parse`, `UTC`, every getter in local time and UTC, the string forms (`toString`, `toDateString`, `toTimeString`, `toISOString`, `toUTCString` and Annex B's `toGMTString`, and the `toLocale` forms, which have no locale until Intl), `toJSON`, and @@toPrimitive.
- `Math`, every function and constant but `sumPrecise`.
- `JSON.parse` (with a reviver) and `JSON.stringify`.
- `Map` (with `groupBy`, `getOrInsert`, and `getOrInsertComputed`) and `Set` (with `union`, `intersection`, `difference`, `symmetricDifference`, `isSubsetOf`, `isSupersetOf`, and `isDisjointFrom`), with their iterators; `WeakMap`, `WeakSet`, `WeakRef`, and `FinalizationRegistry`.
- `Iterator` (only for subclasses), the `constructor` and @@toStringTag accessors of Iterator.prototype, `Iterator.from` with %WrapForValidIteratorPrototype%, `Iterator.concat`, and the helpers of Iterator.prototype: `drop`, `every`, `filter`, `find`, `flatMap`, `forEach`, `map`, `reduce`, `some`, `take`, and `toArray`, with %IteratorHelperPrototype%, and from proposals `chunks`, `includes`, `join`, and `windows`.
- `isNaN`, `isFinite`, `globalThis`, `NaN`, `Infinity`, `undefined`, and the host's `print`.

## Contract

- `JSRuntime`: a noncopyable struct owning one agent's heap (`heap`), realms, loaded code, and run loop. `evaluateScript(_:realm:)` parses, compiles, and runs a Script and returns its completion value, or throws `JSEvaluationError` (`.syntax`, `.unsupported` for what the compiler cannot do yet, `.uncaught` with the thrown value). `compile(_:)` and `run(_:realm:)` do the two halves. Top-level declarations persist between scripts in a realm.
- `display(_:)` shows a value the way a console does, without running user code. `string(of:)` and `property(_:of:)` are ToString and GetValue for embedders.
- Host functions: `HostFunction` is `(inout JSRuntime, HostCall) throws(JSThrow) -> JSValue`. `defineFunction(_:length:on:realm:_:)`, `defineProperty(_:_:on:)`, `makePlainObject(realm:)`, `globalObject(realm:)`, `argument(_:_:)`, `arguments(_:)`, and `makeError(_:_:)` (a `JSThrow` holding a new error object of an `ErrorKind`).
- `callFunction(_:this:arguments:)` and `constructFunction(_:arguments:newTarget:)` are Call and Construct from Swift.
- `timeZone` is Date's local time zone, `TimeZone.current` unless the embedder sets another.
- `output` is where `print` writes. `stepLimit` stops a runaway script with an uncatchable throw; `maximumCallDepth` and `maximumNestedRuns` turn deep recursion into a RangeError.

Consumed: `Packages/JSBytecode/`, `Packages/JSHeap/`, `Packages/JSNumerics/`, and `Packages/JSParser/`, by relative path.

## Conformance

test262's `test/language` and `test/built-ins`, pinned to JSParser's commit, are fetched by `script/bootstrap` into `Suites/test262` with the `harness` folder. `Tests/JSInterpreterTests/Test262Tests.swift` runs every test file in every mode its front matter asks for (`sloppy`, `strict` with `"use strict";` in front, or `module`), each in a fresh runtime, with `assert.js`, `sta.js`, and the test's includes run first as scripts of their own (none for a `raw` test), and `$262` with `global`, `gc`, and `evalScript`.

- A test with `negative: phase: parse` passes if parsing throws a SyntaxError. One with `phase: runtime` passes if it throws an error whose constructor's `name` is the expected type. Every other test passes if it throws nothing (an `async` test must also print `Test262:AsyncTestComplete`). A construct the compiler does not support fails the run; it never counts as a SyntaxError. Modules fail until there are modules.
- Each run is limited to 5,000,000 loop iterations and calls (`Test262Run.stepLimit`).
- The expected failures are in `Tests/ExpectedFailures/<directory>.txt`, one run per line (`file.js mode`). An unlisted failure fails the test, and so does a listed run that passes, so the lists only shrink. After a fix, `JSINTERPRETER_RECORD_EXPECTED_FAILURES=1 script/test` rewrites them; read the diff before committing.
- The two folders are two tests, run one after the other. Each scores directories on at most four threads outside CI and on every core in CI (`JSINTERPRETER_TEST262_THREADS` overrides). The whole run takes under two minutes on an 8-core Apple M1 in a debug build at four threads (language about 40 seconds, built-ins about 65), so all of it is part of `script/test` and CI runs all of it. Each prints its totals per top-level folder and reports to `project/CONFORMANCE.md`.
- While working, run one directory at a time: `script/test built-ins/Array built-ins/JSON` runs only the test262 tests below those directories (it sets `JSINTERPRETER_TEST262`), checks only their lists, and records only them with `JSINTERPRETER_RECORD_EXPECTED_FAILURES=1`. A partial run reports no conformance numbers. `JSINTERPRETER_TEST262_VERBOSE=1` prints why each failing run failed.
- `built-ins/RegExp/CharacterClassEscapes` and `built-ins/RegExp/property-escapes` run only when named (`Test262.slowDirectories`): they match every code point through the interpreter, minutes in a debug build. JSRegExp runs the generated property escape tests itself in a release build.

| test262 `test/built-ins` | Passing | Runs |
|---|---:|---:|
| all | 22,314 | 46,235 |

| test262 `test/language` | Passing | Runs |
|---|---:|---:|
| all | 25,876 | 44,709 |
| expressions | 12,444 | 21,394 |
| statements | 9,495 | 18,119 |
| literals | 868 | 1,041 |
| identifiers | 415 | 535 |
| block-scope | 286 | 287 |
| function-code | 235 | 281 |
| asi | 204 | 204 |
| types | 187 | 211 |
| arguments-object | 234 | 460 |
| module-code | 2 | 602 |
| eval-code | 15 | 454 |

Most failures are built-ins that do not exist yet (J-4), then async functions, private names, and `yield*` (not compiled yet), then modules and `eval`.

## Benchmark

`script/benchmark` builds and runs `JSInterpreterBenchmark` in release mode; it is not part of the test run. It times small programs from source to result, and the dispatch prototypes that chose the bytecode's design (see `Packages/JSBytecode/AGENT.md`). Apple M1, Swift 6.4.2, best of 5:

| Program | Work | Milliseconds | Nanoseconds per unit |
|---|---:|---:|---:|
| loop with arithmetic, in a function | 10,000,000 iterations | 539.9 | 54.0 |
| property access on one shape, in a function | 10,000,000 iterations | 570.1 | 57.0 |
| closures: make one and call it | 1,000,000 closures | 605.0 | 605.0 |
| the arithmetic loop at a Script's top level | 10,000,000 iterations | 893.1 | 89.3 |
| recursive calls (`fib(25)`) | 242,785 calls | 47.4 | 195.1 |

For scale: the dispatch prototype runs a five-instruction counting loop in 13.7 ns per iteration, so the run loop spends about 6 ns per instruction against the prototype's 2.7. A call costs about 190 ns; the profile shows it in frame setup (growing and shrinking the register file, the frame array, loading the callee's code) and in copies the optimizer does not remove. Making a closure costs about 600 ns: a function object, its `length` and `name`, and for a constructor its `prototype` object. These are the first places to look.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **Iterator helpers are Swift step functions, not suspended closures.** The specification writes each helper as an abstract closure that yields; here an Iterator Helper keeps its [[UnderlyingIterator]], callback or count, counter, [[GeneratorState]], and flatMap's inner iterator in internal slots (`IteratorHelperRecord`), and `next` runs the helper's step from those slots to its next value. Rejected: running the helpers on the generator machinery, which suspends bytecode frames, not Swift code.
- **Date's local time is Foundation's `TimeZone`, asked one instant at a time.** LocalTime asks `secondsFromGMT(for:)` at the instant. UTC of a local time tries the offsets a day before and a day after and keeps the instants that map back to it: the earliest when there are two (clocks fall back), and the offset from before the transition when there is none (clocks spring forward), as ECMA-262 asks. A transition closer than a day to another is not handled. Rejected: a table of transitions (Foundation already has one), and the `TZ` environment variable in tests (process-wide, so it races between parallel tests); tests set `timeZone` instead.
- **Date.parse reads the Date Time String Format strictly, then a small fallback.** A string in the format with a field out of range (`2019-02-30`, `24:01`) does not reach the fallback. The fallback reads what `toString` and `toUTCString` print and the common `Month day year` and `M/D/Y` forms, skipping text in parentheses and rejecting any word it does not know, so `Date.parse` round-trips every string Date makes. Two-digit years are 1950 to 2049.

- **A RegExp object names its matcher in the runtime's `RegExpMatcherTable`.** A compiled `JSRegExpMatcher` is Swift data the heap cannot hold, so [[RegExpMatcher]] is a position in a table keyed by source and flags; RegExp objects made from one literal, or the same pattern, share a matcher, and evaluating a literal compiles nothing after the first time. Matchers are never freed, so a program that builds endless distinct patterns grows the table; a table weak in its objects is the fix if that matters.
- **A search that runs past 50,000,000 matcher steps throws a RangeError.** The specification says nothing about catastrophic backtracking; a RangeError (as for too-deep recursion) is catchable and names the cause, and the limit is far above what any test262 pattern needs. Rejected: tying it to `stepLimit`, which counts loop iterations and calls, a different unit.
- **test262's code-point sweeps of RegExp run only when named.** `CharacterClassEscapes` and `property-escapes` take minutes through a debug interpreter, so `script/test` skips them unless a selection names them; their runs leave the totals, which drop by 1,250 runs and lose no pass. JSRegExp checks the generated property escape tests in release mode.

- **Map and Set keep their entries in place and never compact.** `values` holds the entries in insertion order and `positions` finds a key's place; keys are canonicalized first (-0 as +0, a string as its atom), so SameValueZero is identity and a Swift dictionary does the lookup. A deleted entry becomes `.empty` where it was, and `clear` empties every entry rather than the array, so an iterator's position stays right through any change and sees entries added later. The cost is that a Map with heavy churn grows until it is collected; compacting when no iterator is live is the fix when profiles ask.
- **Weakness is the heap's ephemerons.** A WeakMap's or WeakSet's entries, and a WeakRef's target, are `ephemerons` keyed by the object or unregistered symbol itself. A WeakRef's target is also kept by a persistent root until the job ends (AddToKeptObjects); `run` calls `clearKeptObjects()` when a Script finishes.
- **FinalizationRegistry cleanup is the embedder's job to schedule.** A collection moves the held values of dead targets to the registry's `finalized`; `runFinalizationCleanup()` calls the callbacks, and the embedder calls it where HostEnqueueFinalizationRegistryCleanupJob's job would run, such as between tasks. It is the first host job; Promise reactions will be the next, through the same kind of seam when Promise lands.
- **Intrinsics made by installers live in `Realm.intrinsics`.** `realm[.mapPrototype]` and the rest are a keyed table, so a new family adds an `Intrinsic` case rather than a field and an argument to CreateRealm's initializer.

- **Array.prototype's methods follow the specification's generic steps, with no fast paths.** Every method works through [[Get]], [[HasProperty]], and the "OrThrow" operations on any array-like, counting each iteration toward the step limit, and roots what it holds across calls into scripts. Index ranges are walked with strides, never materialized, since an array-like's `length` may be 2^53 - 1. Dense-array fast paths wait for profiles. `sort` is a stable bottom-up merge sort whose comparisons may throw.
- **JSON.parse reads code units straight into heap values.** `JSONParser` runs no user code, so it needs no roots until the reviver runs; nesting past 2,000 levels is a SyntaxError rather than a native stack overflow, and the reviver and `stringify` count their recursion toward `maximumNestedRuns`. The json-parse-with-source additions (`JSON.rawJSON`, the reviver's context argument) are not here yet.

- **The Function constructor checks its pieces with JSParser, then compiles a Script.** CreateDynamicFunction builds the specification's source text, then parses `(function (params\n) {})` and `(function () {\nbody\n})` on their own: each must be exactly one parenthesized function expression, so neither piece can close the function early or open a comment the other closes. The whole text is then compiled as `(source)` and run with `runNested`, which keeps the step count, in the running realm's global scope. Rejected: a parse mode for bare parameter lists and function bodies in JSParser (a change to another package for what two extra parses settle). Generator functions made from strings wait for %GeneratorFunction%.
- **`caller` and `arguments` are only the restricted accessors.** %Function.prototype% gets the %ThrowTypeError% accessors (AddRestrictedFunctionProperties), and sloppy functions get no own `caller` or `arguments`, an implementation extension the specification allows but does not require. test262's tests of that extension (feature `caller`) fail; they used to pass only because `Function.prototype.caller` was missing.
- **`JSRuntime.addRealm()` makes another realm for an embedder.** test262's `$262.createRealm` uses it, so the cross-realm tests (`proto-from-ctor-realm` and the rest) run. GetPrototypeFromConstructor still falls back to the running realm, not the constructor's.
- **Object operations that call user code live in `ObjectOperations.swift`.** `defineOwnProperty`, `definePropertyOrThrow`, `createDataPropertyOrThrow`, `set` (calling setters), `setOrThrow`, `deletePropertyOrThrow`, and the integrity levels turn the heap's answers into language errors; `forEachValue` iterates from Swift and closes the iterator when its body throws. Built-ins use these rather than the heap's internal methods directly, so a Proxy later needs one place changed.

- **Built-ins keep their internal slots in JSHeap's `InternalSlots`.** `InternalSlotKind` numbers the kinds ([[BooleanData]], [[ErrorData]], a String Iterator's state, and the rest as they come), and `makeObject(prototype:slots:values:)`, `hasSlots`, and `slotValue` read and make them. ToObject makes real wrappers, and the engine's own errors have [[ErrorData]], so `Object.prototype.toString` and `Error.isError` see them. Rejected: hidden symbol-keyed properties, which `Reflect.ownKeys` would show; generators and class fields still use them, and move over when they are next changed.
- **String objects make their index properties up front.** StringCreate defines each code unit as a non-writable, enumerable, non-configurable property and `length` beside it, instead of a String exotic kind in the heap whose [[GetOwnProperty]] computes them. Every observable answer is the same; the cost is a property per code unit, paid only by `new String` and ToObject of a string, never by a method call on a primitive. Revisit if profiles show long String objects.
- **GetSubstitution takes a `SubstitutionMatch`.** The matched text, the string, the position, the captures, and the named captures travel together, so RegExp's @@replace can reuse it.
- **The global symbol registry is the runtime's, keyed by code units.** Its symbols are persistent roots: a registered symbol never dies, as the specification's CanBeHeldWeakly assumes.
- **A failing test262 run says why.** `Test262Run.failure()` returns the reason (the thrown error's string, a compile error, a missing async completion), and `JSINTERPRETER_TEST262_VERBOSE=1 script/test built-ins/X` prints it for each failing run. A Swift trap inside a run (an out-of-range index, say) hangs `swift test` instead of failing it; run the directory alone with `timeout` to find it.
- **ArraySetLength's conversions are the interpreter's.** When the heap answers `needsPrimitive` for an object assigned to an array's `length` (by [[Set]] or `Object.defineProperty`), `arrayLengthNumber` runs ToNumber twice (ToUint32's and ToNumber's ToPrimitive, as the specification observes) and the heap is asked again with the Number.

- **test262's built-ins run in `script/test`, on four threads locally.** The full run (language and built-ins) is under two minutes at four threads, inside CI's 20-minute job, so it needs no separate script; CI runs it on every core. The run used to take every core, which overheated a laptop shared with other agents, so outside CI it takes four, and `script/test <directories>` runs a subset while working. Rejected: a separate `script/test262` left out of `script/cibuild`, since a ratchet CI does not run stops being a ratchet.
- **Built-in loops count toward the step limit.** `countStep()` is called once per iteration of a built-in's loop over an array-like (`join`, `map`, `push`, CreateListFromArrayLike), so `Array.prototype.join.call({ length: 1e15 })` stops like a script's own loop. It is not a safepoint: a built-in may hold unrooted values.

- **A suspended generator keeps its registers in an environment cell.** `generatorStart` and `yield` copy the frame's registers into a cell held by the generator (under a symbol no script can reach, with the code, the position, and [[GeneratorState]] as numbers beside it) and leave the frame the way `return` does; `next`, `throw`, and `return` copy them back into a new frame on top of the register file and run it in a nested run loop. The cell is traced like any environment, so a suspended generator keeps what its frame held alive. A generator is resumed from Swift, so it counts toward `maximumNestedRuns`. Rejected: keeping suspended frames on a side stack (a generator can outlive the call that made it and be resumed from anywhere), and a heap cell kind for generators (the cell and four properties are enough until profiles say otherwise).
- **A class constructor's [[Fields]] is a hidden array property.** `setClassFields` stores the keys and initializer functions in an array under a symbol no script can reach, and `initializeFields` reads it from the running constructor (the callee register). A derived constructor's frame starts with `this` empty; `super()` constructs the constructor's [[Prototype]] with the frame's `new.target`, binds `this`, and runs the fields. An arrow function copies its enclosing function's [[HomeObject]] when it is made, so `super.x` works inside it. Rejected: a new heap slot for fields, since the heap would gain a class-specific field for what an array already holds. Known gap: an arrow function inside a derived constructor captures `this` when it is made, so one made before `super()` sees it unbound.
- **Global bindings have inline caches too.** A `getGlobal` or `setGlobal` caches the slot of the realm's hidden declarative-record object or of the global object, checking the hidden one first so a lexical binding wins. A cached global-object slot stays right because the hidden object only gains names in `declareGlobals`, which empties every cache. A binding in its temporal dead zone holds `JSValue.empty` in the hidden object (never a language-visible property) and a constant is read-only there, so neither needs a side table. Measured: a loop at a Script's top level went from 146.5 to 89.3 ns per iteration, and `fib(25)` from 256.7 to 195.1 ns per call.
- **Loaded code is a class.** `LoadedCode` holds the code block, its constants as heap values, its names as property keys, and the numbers of its nested functions; the run loop's state copies out the arrays it reads on every instruction. As a struct, every access to it copied every array of the code block (retains and releases): `fib` took 334 ns per call before, 257 after.
- **Calls between scripts do not recurse natively.** A `call` or `construct` instruction on an ECMAScript function pushes a frame in the same run loop, whose window starts at the caller's callee register (so arguments are not copied), and `return` pops it. Only calls from Swift (getters, setters, `valueOf`, callbacks of built-ins, the embedder) start a nested run loop, bounded by `maximumNestedRuns`. So `maximumCallDepth` frames of recursion need no native stack, and an exception unwinds frames in a loop, looking up each frame's handler table, stopping at the frame a run loop started with.
- **The register file is the heap's root stack.** A frame's registers are a window of it, grown on call and shrunk on return, so every value a frame holds is a root and a safepoint needs no stack map. Safepoints are at back edges, calls, and returns; nothing allocates in between that needs a root, because allocation never collects.
- **Run loop state lives in a local struct passed `inout`.** The position, the frame's base, and the arrays the instructions index are in `ExecutionState`; the heap is a stored property of the runtime, which the run loop owns `inout`. Rejected: keeping the current frame in the frame array and reading it on every instruction.
- **The dispatch is a flat switch with a fallback.** The run loop's switch has the most frequent instructions, one line each; its `default` calls a second function with the rest, split again by group to stay within 50 lines per function. A rare instruction pays a second switch; a frequent one pays nothing (see JSBytecode's decisions for the measurements).
- **Host functions are a table of Swift functions, numbered in the heap.** Each built-in is a static function of type `HostFunction`, registered once per realm; the heap's host function slot holds its number and a data value (the error constructors keep their kind there). Rejected: closures written inline in the installation code, which the formatter and the linter cannot agree on, and which make installation functions too long.
- **Arrow functions capture `this` and `new.target` in their function object.** The heap's `FunctionSlots` has `lexicalThis` and `lexicalNewTarget`, set when the arrow is made, and the frame of an arrow starts with them in register 1 and as its `new.target`. Classes will need derived constructors' arrows to read `this` after `super()`, from an environment instead.
- **Closures use the heap's environments, one per scope with captured bindings.** Each environment is an object row with a parent link and slots, kept in a register while its scope runs; JSBytecode decides which scopes get one. Measured with the closure benchmark: 605 ns to make a closure over a parameter and call it once, of which the environment is one allocation; the function object and its properties cost more.
- **Arguments objects are unmapped.** Every arguments object is CreateUnmappedArgumentsObject's, even in sloppy functions with simple parameters, where the specification maps indices to the parameters. The mapped exotic object is a later change; test262's `arguments-object` folder tracks it.
- **The test262 run is part of `script/test`.** It takes about 40 seconds in a debug build on threads with 256 MB stacks (the parser, the compiler, and nested run loops recurse), well under the minute the task allows. Each run gets a fresh runtime, and the harness files are compiled once and shared.
- **The front matter is read with a copy of JSParser's YAML subset parser.** A test target cannot depend on another package's test target, and moving the parser into a library for two test targets is a shared change for later. `Test262Metadata` here also reads `includes`.

### Ideas taken from other engines

No code was copied. Ideas, from public design documents: inline caches keyed by shape (V8, SpiderMonkey), frames as windows of one register file (Lua, JavaScriptCore), handler tables for exceptions (JavaScriptCore), and a global property cache invalidated wholesale on rare events (SpiderMonkey's and V8's global property cells, in a much simpler form).
