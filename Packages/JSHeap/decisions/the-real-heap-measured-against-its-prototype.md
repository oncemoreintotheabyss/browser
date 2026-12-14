# The real heap, measured against its prototype

The object-storage table's last row is `JSHeap` itself, driven through its public API from the benchmark's module: every property access is a [[Get]] or [[Set]] by key, with the shape lookup and no inline cache.

| `JSHeap` through its public API | Bytes per object | Build | Chase | Rewire | Trace | Drop half and collect |
|---|---:|---:|---:|---:|---:|---:|
| first version | 73 | 1062.9 | 179.6 | 248.1 | 139.8 | 343.9 |
| after the changes below | 73 | 325.5 | 134.0 | 149.3 | 140.5 | 232.7 |
| prototype: index arena, inline slots in the row | 48 | 14.6 | 89.7 | 9.0 | 106.1 | 140.7 |

Build is six [[Set]]s per object and rewire one, so a [[Set]] costs about 55 nanoseconds and a [[Get]] about 20 more than the prototype's raw slot read.
What brought it down, found with the Time Profiler, without changing behavior:

- Shape fields are read in place; the shape table's subscript returned a whole `Shape`, retaining and releasing its collections on every lookup.
- A `PropertyKey` is one word, so comparing and hashing it is one word.
- Shapes of up to 8 properties are searched linearly instead of hashed, and each shape checks its first transition before its transition table.
- [[Set]] on an own writable data property of the receiver writes the value directly, and [[Set]] of a new key on an ordinary extensible receiver adds it directly; both are what the specification's longer path computes.
- The collector skips the host-data lookup when no object has host data.

What is left is one shape lookup per access, which is what an inline cache removes: the interpreter should cache (shape, slot) per access site, as the property-lookup table shows (1.1 against 2.6 nanoseconds).
Memory is 73 bytes per object against the prototype's 48: the real row also carries kind, extensibility, prototype, and side-table indices.
