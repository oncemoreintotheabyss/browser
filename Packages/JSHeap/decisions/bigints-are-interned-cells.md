# BigInts are interned cells

A BigInt is a cell of its own arena holding a JSNumerics `BigInteger`, and a weak table from value to cell makes one cell per value, as the atom table does for property keys.
So a BigInt `JSValue`'s bits are its value: `===`, SameValue, SameValueZero, and the interpreter's `Map` and `Set` lookups (which canonicalize a key and then compare bits) need no BigInt case.
The cost is a hash of the value per BigInt made.
Rejected: one cell per result, compared by value (every equality and every keyed collection would need a BigInt branch), and small values inline in the payload (48 bits, but then a value has two encodings unless every operation normalizes; worth it only when profiles show BigInt arithmetic).

The arena and table sit in a class, `BigIntCells`, the one reference type in the heap, because reading a BigInt64Array element makes a BigInt from inside [[Get]] and [[GetOwnProperty]], which are non-mutating.
Rejected: making those internal methods mutating (every caller in the interpreter would change for one element type), and returning the element's bits for the caller to wrap (a new case in `GetResult` and in property descriptors).
