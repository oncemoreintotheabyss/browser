# Object layout: shapes, inline slots, a separate element store

Chosen:

- Named properties are found through a shape: an immutable record of keys, their attributes, and their slot numbers, shared by every object that got the same properties in the same order.
  Shapes form a transition tree, so building two objects the same way gives them the same shape.
  Lookup without a cache walks the shape's chain; with an inline cache it is one comparison of shape numbers and a slot read.
- The first four slots live inline in the object's row; the rest in a per-object overflow array in a side table, so rows stay plain bits.
- An object goes to dictionary mode (its own table of keys, no shared shape) when a property is deleted, when a property's attributes change, or when it has more than 64 named properties, so scripts that use objects as maps do not grow the tree without bound.
- An accessor property takes two slots, getter and setter.
  Attributes (writable, enumerable, configurable) are in the shape entry.
- Keys are an atom (a string) or a symbol.
  Array indices (canonical numeric strings below 2^32 − 1) never reach the shape: every object, not only arrays, keeps them in a separate element store.
  It has a dense part, an array with holes for default-attribute data properties, and a sparse dictionary for the rest (other attributes, accessors, and indices more than 1,024 past the end of the dense part); an index is in one or the other.
  This gives `[[OwnPropertyKeys]]` its spec order for free: indices ascending from the element store, then strings and symbols in creation order from the shape.
- The prototype link is in the object's row, not the shape.
  An inline cache for a property found on a prototype must therefore check the prototype too; moving the prototype into the shape is a later change if that check shows up.

| Candidate | Bytes per object | Build per object | Lookup |
|---|---:|---:|---:|
| dictionary per object | 328 | 355.7 | 12.4 |
| key-value pairs per object | 167 | 31.0 | 3.0 |
| shapes, uncached lookup | 125 | 109.5 | 2.6 |
| shapes, inline cache | 125 | 109.5 | 1.1 |

Building with shapes costs one transition-table lookup per property; a single-transition fast path is the obvious optimization when it matters.
Rejected: a Swift dictionary per object, 5 times slower to look up than an uncached shape and 11 times slower than a cached one, at 2.6 times the memory.
Rejected: pairs per object, cheap to build but no inline cache can validate against it, and lookup is linear in the property count.
