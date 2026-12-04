# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added the collector: non-moving mark-sweep at safepoints, the root stack with scopes, persistent roots, weak references, a trigger policy, and a stress mode that collects at every safepoint and never reuses a row.
- Added `sameValue`, `sameValueZero`, and `isStrictlyEqual`.
- Added `JSHeap` with string and symbol cells and a weak atom table.
- Added `JSValue`, NaN-boxed in 64 bits, and the cell handles `JSString`, `JSSymbol`, and `JSObject`.
- Added the design study: the `JSHeapBenchmark` prototypes for values, object storage, roots, property lookup, and heap ownership, `script/benchmark`, and the decisions they drove in `AGENT.md`.
- Generated the JSHeap package.
