# Object storage: an index arena of fixed-size rows with inline slots

| Candidate | Bytes per object | Build | Chase | Rewire | Trace | Drop half and collect | Teardown | Unsafe lines |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| ARC classes, tracing cycle collector | 121 | 116.0 | 103.3 | 85.4 | 98.1 | 189.6 | 68.7 | 4 |
| Unmanaged classes, mark-sweep | 76 | 25.1 | 88.2 | 13.1 | 89.5 | 148.0 | 8.0 | 14 |
| index arena, slot array per object | 81 | 86.5 | 161.5 | 25.7 | 153.4 | 263.0 | 13.9 | 0 |
| index arena, shared slot array | 45 | 23.6 | 131.0 | 10.5 | 120.6 | 210.0 | 0.0 | 0 |
| index arena, inline slots in the row | 48 | 13.1 | 79.9 | 8.0 | 93.6 | 127.4 | 0.0 | 0 |
| raw pages, fixed cells, pointer values | 60 | 19.4 | 74.2 | 12.1 | 69.8 | 112.8 | 0.1 | 40 |

Chosen: every object is one fixed-size row in an array owned by the heap, named by its index, and rows never move.
A row holds the object's shape, prototype, flags, and its first four slots inline (an `InlineArray`); anything larger lives in side tables indexed from the row.
Strings and symbols are rows in arrays of their own.
This is the same design `Packages/DOM/` chose for nodes, for the same reasons.

It needs no unsafe code at all: a stale or wrong index is a bounds-checked array access, never undefined behavior.
It allocates fastest and rewires fastest of everything measured, is within 10% of raw pages on pointer chasing and 13% on collection, and uses the least memory but one.

Rejected:

- ARC classes with a cycle collector.
  Slowest nearly everywhere (9 times slower to allocate, 10 times slower to store a reference) at 2.5 times the memory, because every reference store is a retain and a release.
  And it does not even save the tracing: Swift does not expose reference counts, so a cycle collector cannot find external references the way CPython's does, and needs explicit roots, which makes it a tracing collector running on top of ARC.
- Unmanaged classes with mark-sweep.
  ARC defeated, but no faster than the arena, and a stale value is a dangling pointer: reading through it is undefined behavior.
  Every field access in the engine would be unsafe code.
- An arena whose rows each own a Swift array of slots.
  One allocation per object and two dependent loads per access: 2 times slower than inline slots to chase and 6.6 times slower to allocate.
- An arena with every object's slots in one shared array.
  No allocation per object, but two dependent loads per access (the row, then its slots) make it 1.6 times slower to chase than inline slots.
- Raw pages of self-allocated cells addressed by pointer, as C and C++ engines do.
  The fastest tracer (25% faster than the arena), but all of the heap is unchecked pointer arithmetic, and the arena is close enough everywhere else.
  The heap's API hides the representation, so this can be revisited later behind it if profiles show the tracer is the bottleneck.
