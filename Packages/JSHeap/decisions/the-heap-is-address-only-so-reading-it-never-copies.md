# The heap is address-only, so reading it never copies it

`JSHeap` holds one stored property of existential type that holds nothing, `addressOnly`, so that Swift treats the struct as address-only.
A noncopyable struct of plain fields is loadable, and Swift 6.4 copies a loadable struct onto the stack before calling a non-mutating method on it through a stored property of its owner: every `runtime.heap.get(...)`, `callableSlots(of:)`, or `cachedValue(of:_:)` began with a `memcpy` of the whole heap, 416 bytes.
An address-only struct is passed by address instead.
Measured in cycles on JSShell release builds, three runs each: a loop calling a class method and `Array.prototype.push` went from 10.6 to 8.7 billion, a loop reading and writing one object's properties from 4.5 to 3.5 billion.

Rejected:

- `@_addressableSelf` on each method: an experimental feature, and it would have to go on every method that reads the heap.
- Making the heap's hot methods `mutating` so they take the heap `inout`: it says they change the heap when they do not, and there are hundreds.
- Making them `@inlinable`: it exposes the heap's storage to other modules, and an inlined read can still copy.
- An `Atomic` or `Mutex` field, which is address-only too: it suggests the heap is shared between threads, which it never is.

The cost is one empty existential container, 32 bytes, per heap.
Check a profile for `_platform_memmove` under heap calls after changing the struct's fields: if a new Swift stops copying loadable borrows, the property can go.
