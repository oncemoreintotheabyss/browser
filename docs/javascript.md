# JavaScript

The project's own JavaScript engine. Packages: `JSLexer`, `JSParser`, `JSRegExp`, `JSNumerics`, `JSHeap`, `JSBytecode`, `JSInterpreter`, `JSShell`, plus `EventLoop` and `WebIDL`, which will connect it to pages. Back to [the system map](SYSTEM.md).

## What works

- **Parsing.** The whole ECMAScript lexical and syntactic grammar for scripts and modules, early errors, and a scope analysis pass for the compiler. The syntax tree is flat plain data.
- **Regular expressions.** A pattern parser for every mode (including `v` with set operations) and a backtracking matcher with its own stack, so long inputs cannot overflow the native stack. A step limit guards against catastrophic backtracking.
- **Numbers.** Every numeric conversion the language needs, built on Swift's own shortest round-trip digits and correctly rounded parsing, and arbitrary-precision integers for BigInt.
- **The heap.** NaN-boxed 64-bit values, objects as rows in an index-addressed arena with no unsafe code, shapes with a transition tree, and a mark-sweep garbage collector that only runs at points the interpreter chooses.
- **The interpreter.** A register bytecode and its compiler, and an interpreter that runs every operator and statement, closures, destructuring, spread, `try`/`catch`/`finally`, classes with fields, private names, and `super`, generators with `yield*`, async functions, arrow functions, and methods with `await`, async generators with `yield*`, `for await`, `with`, tagged templates, regular expression literals, direct `eval`, and modules: loaded through a host loader, linked, and evaluated with namespace objects, top-level `await`, `import()`, `import.meta`, and JSON modules (`with { type: "json" }`).
- **The standard library.** Object, Function (including the Function, GeneratorFunction, AsyncFunction, and AsyncGeneratorFunction constructors), Boolean, Number, BigInt, Symbol, String, the Error types with AggregateError, Array, Date (local time from Foundation's time zones), Math, JSON, Reflect, Proxy (every trap, with its invariant checks, and `Proxy.revocable`), Map, Set (with the set methods), WeakMap, WeakSet, WeakRef, FinalizationRegistry, RegExp (with Annex B's `compile` and legacy static properties), Iterator with `Iterator.from`, `Iterator.concat`, `Iterator.zip`, and the iterator helpers, the URI functions (`encodeURI`, `decodeURI`, and their Component forms), and Annex B's `escape` and `unescape`. Promise (the constructor, `then`, `catch`, `finally`, `Promise.resolve`, `Promise.reject`, `try`, `withResolvers`, and the combinators, the await dictionary proposal's `allKeyed` and `allSettledKeyed` among them), with a job queue the embedder drains or hands to its event loop, and a hook for unhandled rejections. Built-in objects keep real internal slots in the heap; the weak collections use the collector's ephemerons. An embedder can make more realms, and a built-in function works in its own realm, as do constructors' default prototypes.
- **A REPL.** `JSShell` is a REPL and script runner.
- **Binary data.** ArrayBuffer (resizable, with `transfer`, and immutable), SharedArrayBuffer (growable), every typed array (the BigInt ones included), as integer-indexed exotic objects in the heap, Uint8Array to and from base64 and hex, DataView, and Atomics apart from waiting.

## Conformance (test262)

These run:

- `test/language` and `annexB/language`: what must parse and what must be rejected.
- `test/language` and `test/built-ins`, through the interpreter.
- The generated RegExp property and set tests.

How many pass is on [the conformance site's JavaScript page](https://oncemoreintotheabyss.github.io/spec/javascript/).

The parse failures are all proposals not in ECMA-262 (decorators, `import defer`, `import source`). The built-ins run leaves out two RegExp folders that sweep every code point and take minutes in a debug build. Temporal runs in the ISO 8601 calendar and the Intl era and monthCode proposal's others (Buddhist, Chinese, Coptic, Korean, Ethiopian, Gregorian, Hebrew, Indian, Hijri, Japanese, Persian, and Minguo), with named time zones from Foundation; `intl402` runs. Intl has `Intl.Locale`, `Collator`, `DateTimeFormat` (Dates and Temporal objects, and ranges), `DisplayNames`, `DurationFormat`, `ListFormat`, `NumberFormat` (every style and notation, and ranges), `PluralRules`, `RelativeTimeFormat`, and `Segmenter`, over the Intl package's CLDR data and Foundation.

## What does not work yet

- **The rest of the standard library.** Atomics' `wait`, `waitAsync`, and `notify`, and the transitions of Temporal's named time zones. FinalizationRegistry callbacks run only when the embedder calls `runFinalizationCleanup()`, a seam for the event loop.
- **Pages.** The engine is not connected to the DOM. `WebIDL` parses the web platform's interface definitions (1,173 interfaces) for a binding generator that does not exist yet, and `EventLoop` models the HTML event loop, which runs the Swift engine's page timers, with a seam for the interpreter that is not wired yet.
- **Speed.** About 54 ns per iteration of a simple loop and 195 ns per call in a release build. Call setup and closure creation are the known costs. There is no JIT. The interpreter has to be fast on its own, since iOS does not allow third-party JITs today, but nothing in the design rules one out.

## Decisions worth knowing

- **A standalone engine, like V8.** No JavaScript package depends on the DOM or rendering; the browser embeds the engine through generated bindings, and the renderer could use JavaScriptCore instead through the same seams. The embedding API grows from what the bindings need and is frozen and extracted later; see "Two seams, not one" in [the plan](../project/PLAN.md).
- **Register bytecode,** chosen by measuring a prototype: the same loop took about 14 ns per iteration against about 26 for a stack machine.
- **Collection only at safepoints.** Allocation never collects, so built-in functions do not have to protect their temporaries, the usual source of collector bugs.
- **The heap is a noncopyable value passed `inout`.** Swift proves single ownership at compile time at no run-time cost.
- **Built-ins follow the specification's generic steps.** Every Array method works on any array-like through the internal methods, with no fast paths yet; each loop counts toward the step limit, so a built-in over a huge array-like stops like a script's own loop.
- **One spec deviation in the event loop.** After each microtask the loop restores the outer task rather than clearing it, so a repeating timer whose callback queues a microtask cannot escape the 4 ms clamp.

## Read more

- `AGENT.md` in each package listed above; `Packages/JSHeap/AGENT.md` has the full design study with its benchmarks.
- Issues 12, 137, 15, 190, 162, 207, 272, 248, 221
