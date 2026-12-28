# JSInterpreter

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

JSInterpreter runs `JSBytecode` code over a `JSHeap`: the run loop, frames and calls, exceptions and unwinding, safepoints, inline caches, realms with a minimal set of intrinsics, the global environment, and the abstract operations the bytecode needs (ToPrimitive, ToNumber, ToString through JSNumerics, ToPropertyKey, ToObject, the comparison and equality algorithms, OrdinaryHasInstance, GetValue and PutValue, Call and Construct, GetIterator and its relatives).

The built-in library is J-4 (issue 272), arriving one family per pull request.
What exists:

- `Boolean`, `Number` (every constant, `isFinite`, `isInteger`, `isNaN`, `isSafeInteger`, and the prototype's `toExponential`, `toFixed`, `toLocaleString`, `toPrecision`, `toString`, `valueOf` through JSNumerics), `parseFloat`, `parseInt`.
- The URI handling functions `decodeURI`, `decodeURIComponent`, `encodeURI`, and `encodeURIComponent`.
- `Symbol` with all thirteen well-known symbols and explicit resource management's `dispose` and `asyncDispose`, `Symbol.for` and `keyFor`, and the prototype's `description`, `toString`, `valueOf`, and @@toPrimitive.
- `String` (`fromCharCode`, `fromCodePoint`, `raw`) and String objects; the prototype's `at`, `charAt`, `charCodeAt`, `codePointAt`, `concat`, `endsWith`, `includes`, `indexOf`, `isWellFormed`, `lastIndexOf`, `localeCompare`, `normalize`, `padEnd`, `padStart`, `repeat`, `replace`, `replaceAll`, `slice`, `split`, `startsWith`, `substring`, the four case conversions, `toString`, `toWellFormed`, `trim`, `trimEnd`, `trimStart` (and Annex B's `trimLeft` and `trimRight`), `valueOf`, Annex B's `substr` and thirteen HTML methods, and @@iterator with String Iterators.
  `match`, `matchAll`, `replace`, `replaceAll`, `search`, and `split` defer to a pattern's symbol methods.
- `RegExp` on JSRegExp's matcher: the constructor, `RegExp.escape`, @@species, regular expression literals, every accessor and method of RegExp.prototype (`exec`, `test`, `toString`, the flags, `source`, @@match, @@matchAll, @@replace, @@search, @@split), match indices (`d`), named groups, and RegExp String Iterators.
  Annex B's `compile` and the legacy static properties (`RegExp.$1` to `$9`, `input`, `lastMatch`, `lastParen`, `leftContext`, `rightContext`, and their aliases), as the legacy RegExp features proposal specifies them.
- `Error`, the six NativeErrors, `AggregateError`, and `SuppressedError`, with [[ErrorData]], `message`, `cause`, `Error.isError`, `Error.prototype.toString`, and the `Error.prototype.stack` accessor, whose getter gives the stack trace the error recorded when it was made (`ErrorStackTrace.swift`), JavaScriptCore's `name@url:line:column` per frame, innermost first, and `name@[native code]` for a built-in running between frames.
  Only bytecode frames are recorded, not host functions', and an error a host function makes when called other than by a call or `new` instruction (a getter, say) may show its innermost frame's previous call.
- `Object` with every function of ECMA-262 section 20.1.2, and `Object.prototype` with `hasOwnProperty`, `isPrototypeOf`, `propertyIsEnumerable`, `toLocaleString`, `toString` with the built-in tags, `valueOf`, and Annex B's `__proto__`, `__defineGetter__`, `__defineSetter__`, `__lookupGetter__`, and `__lookupSetter__`.
- `DisposableStack` with `adopt`, `defer`, `dispose` (also @@dispose), `disposed`, `move`, and `use`, on DisposeCapability Records (`DisposeCapability.swift`) that `using` and `await using` declarations share (`Run/Disposal.swift`).
  A capability is an object no script can reach, its resources in internal slots.
- `AsyncDisposableStack` with `adopt`, `defer`, `disposeAsync` (also @@asyncDispose), `disposed`, `move`, and `use`.
  Its DisposeResources awaits from promise reactions over an `AsyncDisposeRecord` (`AsyncDisposeResources.swift`), as Array.fromAsync does.
- `Reflect`, all thirteen functions.
- Annex B's `escape` and `unescape`.
- `Proxy` and `Proxy.revocable`, with every trap and its invariant checks, proxies anywhere on a prototype chain, and IsArray and GetFunctionRealm through proxies.
- `Function`, %GeneratorFunction%, %AsyncFunction%, and %AsyncGeneratorFunction% (CreateDynamicFunction for normal, generator, async, and async generator functions; every generator function's [[Prototype]] is %GeneratorFunction.prototype%, every async function's %AsyncFunction.prototype%, every async generator function's %AsyncGeneratorFunction.prototype%), %AsyncIteratorPrototype% with @@asyncDispose, %AsyncFromSyncIteratorPrototype% (for `for await` over a sync iterable), and %AsyncGeneratorPrototype% with its request queue and `Function.prototype` (`apply`, `bind`, `call`, `toString` (a script function's [[SourceText]] from its `CodeBlock`, a dynamic function's synthesized text, and the NativeFunction form for the rest), @@hasInstance, and the restricted `caller` and `arguments`), and a sloppy function's own `caller`, null.
- `Array` with `from`, `fromAsync`, `isArray`, `of`, @@species, every method of Array.prototype in ECMA-262 section 23.1.3 (ArraySpeciesCreate where the specification uses it), @@unscopables, and Array Iterators with internal slots.
- `ArrayBuffer`, resizable, with `isView`, @@species, `resize`, `slice`, `transfer`, `transferToFixedLength`, and the `byteLength`, `detached`, `maxByteLength`, and `resizable` accessors.
  Its bytes are JSHeap's `ArrayBufferData`.
  The immutable ArrayBuffer proposal's `immutable`, `sliceToImmutable`, and `transferToImmutable`, with the TypeError every writer (typed array methods in write mode, `set`, `setFromBase64`, `setFromHex`, DataView setters, `transfer`, detaching) throws on an immutable buffer.
- `SharedArrayBuffer`, growable, with @@species, `grow`, `slice`, and the `byteLength`, `growable`, and `maxByteLength` accessors.
  Its block is JSHeap's `SharedDataBlock`, which another agent's runtime on another thread can hold too; typed arrays and DataView take it like any buffer.
- `Atomics` with `add`, `and`, `compareExchange`, `exchange`, `isLockFree`, `load`, `notify`, `or`, `pause`, `store`, `sub`, `wait`, `waitAsync`, and `xor` on integer typed arrays, over shared or unshared buffers.
  The waiter lists are in the block: `wait` suspends the thread until any agent's `notify` or the timeout, for ever with no timeout (see the decisions on blocking).
  `notify` fulfills this agent's `waitAsync` promises at once rather than in a job; another agent's are fulfilled when that agent next runs its timeout jobs (`runDueTimeoutJobs`), which its host does while `isWaitingAsync`.
  A `waitAsync` timeout is a timeout job, which settles the promise with "timed-out" when the host runs it.
  A plain read or write of a shared block, and each read-modify-write, is one critical section of the block.
- `%TypedArray%` with `from`, `of`, and @@species, every method and accessor of %TypedArray%.prototype, and the twelve constructors from `Int8Array` to `BigUint64Array` (`Float16Array` included), over fixed-length, length-tracking, and out-of-bounds views.
  Elements are JSHeap's TypedArray exotic objects.
  Mixing a BigInt and a Number typed array (constructing one from the other, `set`, a species of the other kind) is a TypeError.
  `Uint8Array` has `fromBase64`, `fromHex`, and the prototype's `setFromBase64`, `setFromHex`, `toBase64`, and `toHex`.
- `DataView` with the `buffer`, `byteLength`, and `byteOffset` accessors and a getter and setter for each element type (`getFloat16` and `getBigInt64` included), over fixed-length and length-tracking views.
  Its slots are an `InternalSlotKind.dataView`.
- `Date` with [[DateValue]], `now`, `parse`, `UTC`, every getter and setter in local time and UTC, Annex B's `getYear` and `setYear`, the string forms (`toString`, `toDateString`, `toTimeString`, `toISOString`, `toUTCString` and Annex B's `toGMTString`, and the `toLocale` forms through `Intl.DateTimeFormat`), `toJSON`, and @@toPrimitive.
- `Temporal` in `Builtins/Temporal/`: `Duration`, `Instant`, `Now`, `PlainDate`, `PlainDateTime`, `PlainMonthDay`, `PlainTime`, `PlainYearMonth`, and `ZonedDateTime`, with UTC and offset time zones computed here and named ones from Foundation's `TimeZone`.
  A named zone's identifier is one of IANA's, as Intl's `TimeZoneIdentifiers` lists them, and two named zones are equal by their primary identifiers.
  Each date-bearing object keeps its calendar in its last slot; the ISO 8601 calendar is reckoned here, and the others (`CalendarFromFields.swift`, `NonISOResolveFields.swift`, `CalendarDateRecord.swift`, and the `calendar:` of `ISODate.adding` and `until`) by the Intl package's `CalendarSystem`.
  `getTimeZoneTransition` of a named zone takes its candidates from the zone's TZif data (`TZifTransitions`, read from Foundation's `NSTimeZone.data`) and, past the last one listed, from Foundation's daylight saving time transitions, counting each only where the offset changes.
- `ShadowRealm` with `evaluate` and `importValue`: each instance is a realm of its own from `addRealm()`, and wrapped functions (`Builtins/WrappedFunction.swift`) are host functions whose data is their target.
- `BigInt` on JSNumerics' `BigInteger`: the constructor, `asIntN`, `asUintN`, the prototype's `toLocaleString`, `toString`, and `valueOf`, BigInt objects with [[BigIntData]], every operator with the mixed-type TypeError, ToBigInt, and BigInts in comparisons, equality, `Number()`, and `JSON.stringify`.
- `Math`, every function and constant, `sumPrecise` included (an exact two's complement sum in units of 2^-1074, rounded once).
- `JSON.parse` (with a reviver, given each primitive's source text), `JSON.stringify`, `JSON.rawJSON`, and `JSON.isRawJSON`.
- `Map` (with `groupBy`, `getOrInsert`, and `getOrInsertComputed`) and `Set` (with `union`, `intersection`, `difference`, `symmetricDifference`, `isSubsetOf`, `isSupersetOf`, and `isDisjointFrom`), with their iterators; `WeakMap`, `WeakSet`, `WeakRef`, and `FinalizationRegistry`.
- `Iterator` (only for subclasses), the `constructor` and @@toStringTag accessors of Iterator.prototype, `Iterator.from` with %WrapForValidIteratorPrototype%, `Iterator.concat`, `Iterator.zip` and `zipKeyed` (joint iteration), @@dispose, and the helpers of Iterator.prototype: `drop`, `every`, `filter`, `find`, `flatMap`, `forEach`, `map`, `reduce`, `some`, `take`, and `toArray`, with %IteratorHelperPrototype%, and from proposals `chunks`, `includes`, `join`, and `windows`.
- `Promise` with its constructor, `all`, `allSettled`, `any`, `race`, `reject`, `resolve`, `try`, `withResolvers`, @@species, and the prototype's `catch`, `finally`, and `then`, with capabilities, resolving functions, and reaction and thenable jobs on the runtime's job queue.
  The await dictionary proposal's `allKeyed` and `allSettledKeyed` share `all`'s and `allSettled`'s record and element functions, with the keys in a slot of the record.
- `isNaN`, `isFinite`, `globalThis`, `NaN`, `Infinity`, `undefined`, and the host's `print`.
- `Intl` in `Builtins/Intl/`, on the Intl package's algorithms: the namespace with @@toStringTag, CanonicalizeLocaleList, `getCanonicalLocales`, and `supportedValuesOf` (time zones are Foundation's, as Temporal's are, with `UTC` and the `Etc/GMT` offsets).
  `Intl.Locale` with its options, every accessor of the prototype (`firstDayOfWeek` and `variants` included), `maximize`, `minimize`, and `toString`, and the Intl Locale Info methods (`getCalendars`, `getCollations`, `getHourCycles`, `getNumberingSystems`, `getTimeZones`, `getTextInfo`, `getWeekInfo`) over the Intl package's `LocaleInfo`.
  `Intl.Collator` with every option of the constructor, `compare` (its bound function), `resolvedOptions`, and `supportedLocalesOf`, over the Intl package's `Collator`, and `String.prototype.localeCompare` through it.
  `Intl.DateTimeFormat` with CreateDateTimeFormat's options in spec order, `format` (its bound function), `formatToParts`, `resolvedOptions`, and `supportedLocalesOf`, over the Intl package's `DateTimeFormat`, and Date's `toLocaleString`, `toLocaleDateString`, and `toLocaleTimeString` through it (`Builtins/Intl/DateLocaleMethods.swift`).
  It formats Temporal objects too, each kind by its own format worked out from the components the options asked for (`DateTimeFormatTemporalKind`), a plain object's wall-clock time written in UTC, and Temporal's `toLocaleString` methods go through it (`TemporalLocaleStrings.swift`).
  `formatRange` and `formatRangeToParts` take two Dates or two Temporal objects of one kind (`DateTimeFormatRange.swift`), over the Intl package's PartitionDateTimeRangePattern; the legacy constructor and time zone edge cases are #3183.
  `Intl.ListFormat` with every option of the constructor, `format`, `formatToParts`, `resolvedOptions`, and `supportedLocalesOf`, over the Intl package's `ListFormat`.
  `Intl.Segmenter` with `segment`, its Segments objects (`containing` and the Segment Iterator), `resolvedOptions`, and `supportedLocalesOf`, over the Intl package's `Segmenter`; a Segments object finds every segment once, when it is made, and keeps them in its slots.
  `Intl.DisplayNames` with every option of the constructor, `of`, `resolvedOptions`, and `supportedLocalesOf`, over the Intl package's `DisplayNames`.
  `Intl.RelativeTimeFormat` with every option of the constructor, `format`, `formatToParts`, `resolvedOptions`, and `supportedLocalesOf`, over the Intl package's `RelativeTimeFormat`.
  `Intl.PluralRules` with SetNumberFormatDigitOptions (`NumberFormatDigitOptions.swift`, for NumberFormat to share), `select`, `selectRange`, `resolvedOptions`, and `supportedLocalesOf`, over the Intl package's plural rules and FormatNumericToString.
  `Intl.NumberFormat` with every option of the constructor, `format` (its bound function), `formatToParts`, `resolvedOptions`, and `supportedLocalesOf`, over the Intl package's PartitionNumberPattern, and Number's and BigInt's `toLocaleString` through it; Array's and TypedArray's `toLocaleString` pass their locales and options to each element's.
  Every style and notation is written, the currency style's fraction digits defaulting to CurrencyDigits; `formatRange` and `formatRangeToParts` go through the Intl package's PartitionNumberRangePattern (`NumberFormatRange.swift`).
  `Intl.DurationFormat` with GetDurationUnitOptions for each unit in spec order, `format`, `formatToParts`, `resolvedOptions`, and `supportedLocalesOf`, over the Intl package's `DurationFormat`; a duration is read by Temporal's ToTemporalDuration, so a Temporal.Duration's slots and an ISO 8601 duration string work.
  A Locale keeps only its canonical tag in a slot; its other slots are read from the tag's keywords.
- `eval` as indirect eval (#867), through JSBytecode's `compileIndirectEval`: a construct the compiler does not support yet throws an `Error`, never a SyntaxError.
- Direct eval: a `directEval` instruction whose callee is the realm's %eval% compiles its argument with JSBytecode's `compileDirectEval` against the instruction's site, and runs it as an arrow function made at the call would, with the caller's `this`, `new.target`, home object, and innermost environment.
  Sloppy direct eval's `var`s and functions in a function go in an eval variables object (no prototype) in a slot of the function's variable environment, made by `evalVariables` and filled by `declareEvalVariable`; references are asked of it as of a `with` object.
  A `JSCompileError` with `isSyntaxError` (EvalDeclarationInstantiation's conflicts) is thrown as a SyntaxError.

## Contract

- `JSRuntime`: a noncopyable struct owning one agent's heap (`heap`), realms, loaded code, and run loop.
  `evaluateScript(_:realm:)` parses, compiles, and runs a Script and returns its completion value, or throws `JSEvaluationError` (`.syntax`, `.unsupported` for what the compiler cannot do yet, `.uncaught` with the thrown value).
  `compile(_:)` and `run(_:key:realm:)` do the two halves; `key` names the Script for `import()`.
  Top-level declarations persist between scripts in a realm.
  `compileModule(_:)` and `runModule(_:key:realm:)` compile a Module and load, link, and evaluate it as the module with that key in the runtime's module map, returning the promise of its evaluation, which settles as the embedder runs jobs; loading and linking errors throw.
  `moduleLoader` (`ModuleLoader`) is HostLoadImportedModule: it resolves a specifier against the importing module's key and gives the source of a key, at once.
  Modules run as Source Text Module Records: Link's depth-first search with InitializeEnvironment, ResolveExport through re-exports and `export *`, module namespace objects, and Evaluate with top-level `await` and async parents.
  `import()` loads, links, and evaluates through the same loader at once, resolving against the key of the Script or Module whose code calls it (eval code and the Function constructor take their caller's); `import.meta` is an empty object per module.
  Deferred imports (`import defer * as ns` and `import.defer()`, the deferred import evaluation proposal) link the module but evaluate only its asynchronous dependencies; its deferred namespace, a second namespace object, evaluates it synchronously the first time an export name is looked at, and is a TypeError while that cannot finish at once (`Modules/DeferredEvaluation.swift`).
  `import.source()` loads the module the same way, then rejects with a SyntaxError, as GetModuleSource does for every module this runtime has.
  `type` is the only import attribute (another key is a SyntaxError when loading, a TypeError in `import()`), and `"json"` its only value: a JSON module is a synthetic module whose `default` export is the file's JSON value, keyed apart from the same file as JavaScript.
- `display(_:)` shows a value the way a console does, without running user code.
  `string(of:)` and `property(_:of:)` are ToString and GetValue for embedders.
- Host functions: `HostFunction` is `(inout JSRuntime, HostCall) throws(JSThrow) -> JSValue`.
  `defineFunction(_:length:on:realm:_:)`, `defineProperty(_:_:on:)`, `makePlainObject(realm:)`, `globalObject(realm:)`, `argument(_:_:)`, `arguments(_:)`, and `makeError(_:_:)` (a `JSThrow` holding a new error object of an `ErrorKind`).
- Realms: `addRealm()` makes one with its own intrinsics and global object.
  A host defines the global as InitializeHostDefinedRealm allows: `setGlobalPrototype(_:realm:)` gives the global object a prototype chain the host made (a Window's), and `setGlobalThisValue(_:realm:)` makes another object [[GlobalThisValue]] (a WindowProxy), the `this` of scripts and of sloppy functions called without one, and `globalThis`.
- `detachArrayBuffer(_:)` is DetachArrayBuffer, for an embedder transferring a buffer and for test262's `$262.detachArrayBuffer`.
- `callFunction(_:this:arguments:)` and `constructFunction(_:arguments:newTarget:)` are Call and Construct from Swift.
- `timeZone` is Date's local time zone, `TimeZone.current` unless the embedder sets another.
- The job queue (HostEnqueuePromiseJob): `hasPendingJobs`, `runPendingJobs()` (run every job, and the jobs they queue, then ClearKeptObjects), and for a host with a microtask queue of its own, `takePendingJobs()`, which hands over `PromiseJob` handles to run in order with `runJob(_:)`.
  Jobs run only when the embedder says so; `evaluateScript` and `run` do not run them.
- Timeout jobs (HostEnqueueTimeoutJob): `Atomics.waitAsync`'s timeouts, and functions the host queues with `enqueueTimeout(_:afterMilliseconds:)` for its `setTimeout`.
  The runtime keeps no clock running: the host waits until `nextTimeoutDeadline`, calls `runDueTimeoutJobs(now:)`, then runs the promise jobs they queued.
  `promiseRejectionTracker` is HostPromiseRejectionTracker, told `.reject` and `.handle` with the promise; it must not run script.
  `rejectionReason(of:)` gives a rejected promise's reason, for a PromiseRejectionEvent.
- FinalizationRegistry cleanup (HostEnqueueFinalizationRegistryCleanupJob): after a collection, `hasPendingFinalizationCleanup` says a registry has held values to pass on, and `takeFinalizationCleanupJobs()` hands over a `FinalizationCleanupJob` per registry for the host to queue as a task and run with `runFinalizationCleanup(_:)`, which throws what a callback throws and leaves the rest for the next job.
  `runFinalizationCleanup()` runs them all at once, for a shell, reporting exceptions through `output`.
- `output` is where `print` writes.
  `stepLimit` stops a runaway script with an uncatchable throw; `maximumCallDepth` and `maximumNestedRuns` turn deep recursion into a RangeError.

Consumed: `Packages/Infra/` (the scalar value string check and convert, for `isWellFormed` and `toWellFormed`, and the JSON text parser and QuoteJSONString, for `JSON.parse`, `JSON.rawJSON`, and `JSON.stringify`), `Packages/Intl/` (language tags and ECMA-402's other algorithms, for `Intl`), `Packages/JSBytecode/`, `Packages/JSHeap/`, `Packages/JSNumerics/`, and `Packages/JSParser/`, by relative path.

## Conformance

test262's `test/language`, `test/built-ins`, `test/annexB`, `test/intl402`, and `test/staging`, pinned to JSParser's commit, are fetched by `script/bootstrap` into `Suites/test262` with the `harness` folder.
All five run; `intl402` fails nearly everywhere until Intl exists (see Decisions).
The files in `Test262SkippedFiles.swift` are reported as skipped too, each with the issue that would let it run: they take minutes in a debug build, in places the step limit does not reach.
The tests are two targets: `JSInterpreterTests` holds the unit tests, and `JSInterpreterConformanceTests` the ratchets (test262, JSONTestSuite, the WebAssembly spec tests, and the web-platform-tests files not run yet), with ConformanceRunner and WPTSubtests, which only they need.
`swift test --filter JSInterpreterTests` is the fast loop; `script/test` runs both.
`Tests/JSInterpreterConformanceTests/Test262Tests.swift` runs every test file in every mode its front matter asks for (`sloppy`, `strict` with `"use strict";` in front, or `module`), each in a fresh runtime, with `assert.js`, `sta.js`, and the test's includes run first as scripts of their own (none for a `raw` test), and `$262` with `global`, `gc`, `evalScript`, `createRealm`, `detachArrayBuffer`, `IsHTMLDDA` (a host function with Annex B's [[IsHTMLDDA]], which JSHeap's `typeOf` and the interpreter's ToBoolean and IsLooselyEqual treat as undefined), and `agent` (`start`, `broadcast`, `getReport`, `sleep`, `monotonicNow`), with a global `setTimeout` on the runtime's timeout jobs, which a run goes on running for up to two seconds after its script ends.
  `$262.agent.start` runs its script in a runtime of its own on a thread of its own (`Test262AgentThread`), whose `$262.agent` has `receiveBroadcast`, `report`, `leaving`, `sleep`, and `monotonicNow`; `broadcast` hands each agent a SharedArrayBuffer over the same block.
  Every wait between agents gives up after twenty seconds, so a test whose agents never answer fails rather than hanging.

- A test with `negative: phase: parse` passes if parsing throws a SyntaxError.
  One with `phase: runtime` passes if it throws an error whose constructor's `name` is the expected type.
  Every other test passes if it throws nothing (an `async` test must also print `Test262:AsyncTestComplete`).
  A construct the compiler does not support fails the run; it never counts as a SyntaxError.
  A `module` run compiles the test as a Module (`JSRuntime.compileModule`) and runs it (`runModule`) keyed by its path, with a loader that finds the files it imports (its `_FIXTURE.js` neighbours, or itself) beside it; one with `phase: parse` passes if parsing throws a SyntaxError, one with `phase: resolution` if loading or linking throws the expected type, and one with `phase: runtime` if the evaluation's promise is rejected with the expected type.
  A Script run is keyed by its path too, with the same loader, so `import()` finds its fixtures.
- Each run is limited to 5,000,000 loop iterations and calls (`Test262Run.stepLimit`).
- The ratchets run on ConformanceRunner a directory at a time (`Test262Ratchet`): each directory is a row of its own, and the directories of a folder add up to its row in `project/CONFORMANCE.md`.
  The expected failures are in `Tests/ExpectedFailures/test262/test/<directory>.txt`, one run per line (`file.js mode`).
  An unlisted failure fails the test, and so does a listed run that passes, so the lists only shrink.
  After a fix, `CONFORMANCE_RATCHET=tighten script/test` drops the runs that pass, and `CONFORMANCE_RATCHET=record` rewrites the lists; read the diff before committing.
- Each folder is a test, run one after the other.
  Each scores directories on at most four threads outside CI and on every core in CI (`JSINTERPRETER_TEST262_THREADS` overrides).
  The whole run takes under two minutes on an 8-core Apple M1 in a debug build at four threads (language about 40 seconds, built-ins about 65), so all of it is part of `script/test` and CI runs all of it.
  `staging` adds about two and a half minutes on a laptop at four threads, most of it a few slow files at the end, and `intl402` about 35 seconds.
  Every run its test files' front matter asks for is a case, so the slow directories below are reported as skipped.
- While working, run one directory at a time: `script/test built-ins/Array built-ins/JSON` runs only the test262 tests below those directories (it sets `JSINTERPRETER_TEST262`), checks only their lists, and records only them.
  A partial run reports no conformance numbers.
  `CONFORMANCE_VERBOSE=1` prints why each failing run failed.
- `built-ins/RegExp/property-escapes/generated` runs only when named (`Test262.slowDirectories`): it builds strings of every code point through the interpreter, minutes in a debug build.
  `built-ins/RegExp/CharacterClassEscapes` does the same in about a minute and a half on one thread, and runs with everything else.
  The rest of `built-ins/RegExp/property-escapes`, syntax errors and two small tests, runs with everything else.
  JSRegExp runs and reports the generated property escape tests itself in a release build, so a full run here leaves them out rather than report them as skipped (`Test262.directoriesJSRegExpReports`).

How many pass is on the conformance site: [`test/built-ins`](https://oncemoreintotheabyss.github.io/browser/spec/javascript/test262-built-ins/), [`test/language`](https://oncemoreintotheabyss.github.io/browser/spec/javascript/test262-language/), and [`test/annexB`](https://oncemoreintotheabyss.github.io/browser/spec/javascript/test262-annexb/).

Most failures are built-ins that do not exist yet (J-4), then modules and `eval`.

JSONTestSuite's `test_parsing`, pinned to its latest commit, is fetched into `Suites/JSONTestSuite` for `JSON.parse`, which lives here until JSBuiltins splits out.
`JSONTestSuiteTests` reads every file as bytes (some are not UTF-8), decodes it as UTF-8 (`JSONTestRun`), and calls `JSON.parse` with it in a fresh runtime: a `y_` file passes if it parses, an `n_` file if it throws a SyntaxError ([its row](https://oncemoreintotheabyss.github.io/browser/spec/javascript/jsontestsuite/)).
Failures go in `Tests/ExpectedFailures/JSONTestSuite/test_parsing.txt`, one file name per line, under the same ratchet and switches as test262.

WebAssembly has no package yet (milestone J-12), so its suites are reported here as skipped, in the JavaScript area.
`WebAssemblySpecTests` reports each `.wast` script of the specification's `test/core` (fetched into `Suites/wasm-spec`) under "WebAssembly spec core", a case per top-level `assert_*` command as `WastAssertionCounter` reads them, named by its number.
`WPTNotRunYetTests` reports each test file of web-platform-tests' `wasm` under "wpt wasm", a case per subtest `WPTSubtestCases` finds.

The same test reports web-platform-tests' `js`, `ecmascript`, and `import-maps` (JavaScript in a browser host) as "wpt js", "wpt ecmascript", and "wpt import-maps", not run yet.
`import-maps` belongs to the package that loads module scripts in pages (#473); its row moves there with #985.
Subtests are counted from scripts read only from the folders `script/bootstrap` fetches (`WPTNotRunYetTests.fetchedFolders`); a file whose helper lies outside them counts as a lower bound.

## Coverage

`BuiltinsCoverageTests` holds the built-ins to the lists ECMA-262 and ECMA-402 make of them (#3443), on ConformanceRunner's `CoverageCheck`.
The lists are the specs' ecmarkup biblios, `@tc39/ecma262-biblio` and `@tc39/ecma402-biblio`, which `script/bootstrap` downloads as pinned tarballs into `Suites/`.
Every clause titled by a property path (`Array.prototype.map`, `get RegExp.prototype.flags`, `Math.PI`), and every `built-in function` entry, is a built-in, and a fresh realm is asked from script whether it has each (`Tests/Fixtures/BuiltinsCoverage/implemented.js`).
One that it does not have must be in `Tests/CoverageGaps/ecma262/` or `ecma402/`, in the file of its section, with an issue or a support decision; ConformanceRunner's `AGENT.md` says how the lists are checked and rewritten.

## Benchmark

`script/benchmark` builds and runs `JSInterpreterBenchmark` in release mode; it is not part of the test run.
It times small programs from source to result, and the dispatch prototypes that chose the bytecode's design (see `Packages/JSBytecode/AGENT.md`).
Apple M6, Swift 6.4.4, best of 5, on a machine running other builds (#448):

| Program | Work | Milliseconds | Nanoseconds per unit |
|---|---:|---:|---:|
| loop with arithmetic, in a function | 10,000,000 iterations | 292.8 | 29.3 |
| property access on one shape, in a function | 10,000,000 iterations | 333.2 | 33.3 |
| closures: make one and call it | 1,000,000 closures | 315.0 | 315.0 |
| the arithmetic loop at a Script's top level | 10,000,000 iterations | 536.4 | 53.6 |
| recursive calls (`fib(25)`) | 242,785 calls | 20.6 | 84.8 |

Before #448 the same machine took 508 ns per closure and 155 ns per call.
`getProperty` caches a data property found on a prototype, and String.prototype's for a string (#3340): a method call on a class instance went from 113 to 95 ns and `array.push` from 264 to 246 ns, on a busy machine.
It caches a getter found on a prototype too, and calls it (#3385): reading a class's getter went from 116 to 65 ns and `map.size` from 167 to 79 ns, since every miss had also asked the heap for an entry it could not give.
Most of the difference was the heap's: global bindings were never cached, since the global object is in dictionary mode, and making a function defined `length` and `name` one property at a time.
A call still spends its time in frame setup (growing and shrinking the register file, the frame array, loading the callee's code) and in reference counting of the code it loads.
Making a closure still allocates a function object, and for a constructor its `prototype` object; the collector's sweep of the dead ones is the next cost.
`setProperty` caches what adding a property did, at a site whose write added one (#3389): constructing a class instance with three fields went from 355 to 185 ns, and assigning three properties to an empty object from 238 to 108 ns.
Profile with `sample` on a release build of JSShell running a script, and compare builds by the cycles `/usr/bin/time -l` reports, which vary less than wall time on a busy machine.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
