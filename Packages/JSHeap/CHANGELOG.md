# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Built-in objects can have internal slots, including ephemerons and FinalizationRegistry cells the collector treats weakly.
- Added the register file API over the root stack: `pushRegisters`, `truncateRegisters(to:)`, `registerCount`, and `heap[register:]`.
- Added the inline-cache API: `shapeID(of:)`, `cacheableProperty`, `cachedValue`, and `setCachedValue`.
- Added environments for captured bindings, `copyEnvironment`, and made `JSValue.empty` public for bindings in their temporal dead zone.
- Added function objects: ECMAScript functions, bound functions, and host functions, with `callableSlots(of:)` as the seam for [[Call]] and [[Construct]], `isCallable`, and `isConstructor`; `typeOf` now answers `"function"`.

- Added `HeapStatistics`, and a benchmark row for the real heap through its public API; made [[Get]] and [[Set]] about three times faster on it.
- Added objects: shapes with a transition tree, four inline slots and overflow slots, dictionary mode, an element store for array indices, and the ordinary internal methods [[GetPrototypeOf]], [[SetPrototypeOf]], [[IsExtensible]], [[PreventExtensions]], [[GetOwnProperty]], [[DefineOwnProperty]] with ValidateAndApplyPropertyDescriptor, [[HasProperty]], [[Get]], [[Set]], [[Delete]], and [[OwnPropertyKeys]].
- Added Array exotic objects: ArrayCreate, their [[DefineOwnProperty]], and ArraySetLength.
- Added `typeOf`, `toNumber` for primitives, and `PropertyKey`.
- The collector now traces objects, frees their side tables, and calls an embedder's `HostTracer` for objects with host data.
- Added the collector: non-moving mark-sweep at safepoints, the root stack with scopes, persistent roots, weak references, a trigger policy, and a stress mode that collects at every safepoint and never reuses a row.
- Added `sameValue`, `sameValueZero`, and `isStrictlyEqual`.
- Added `JSHeap` with string and symbol cells and a weak atom table.
- Added `JSValue`, NaN-boxed in 64 bits, and the cell handles `JSString`, `JSSymbol`, and `JSObject`.
- Added the design study: the `JSHeapBenchmark` prototypes for values, object storage, roots, property lookup, and heap ownership, `script/benchmark`, and the decisions they drove in `AGENT.md`.
- Generated the JSHeap package.
