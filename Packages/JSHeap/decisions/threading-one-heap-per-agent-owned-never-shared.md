# Threading: one heap per agent, owned, never shared

Chosen: a `JSHeap` belongs to one agent (a window's event loop, or one worker).
Because it is a noncopyable struct mutated through `inout`, Swift's exclusivity rules prove at compile time that only one piece of code touches it at a time, with no lock and no run-time check.
It can be `Sendable` and still never be shared: noncopyable means it can only be moved to another isolation domain, never duplicated.

`JSValue` and the cell handles are plain bits and `Sendable`, as `NodeID` is; using one with a heap that did not make it is a logic error the heap cannot always detect (see Risks).

Workers each get their own `JSHeap`.
Messages between agents are structured clones: serialized out of one heap and deserialized into the other.
A `SharedArrayBuffer`'s bytes are the one thing agents share: a `SharedDataBlock` outside every heap, behind a lock (see its own decision).

Rejected: a heap isolated to an actor.
Every access from the interpreter would be an `await` or an `assumeIsolated`, and the interpreter is one long synchronous loop.
Rejected: a class marked `@unchecked Sendable` with a lock.
It costs on every access and buys nothing, since JavaScript within one agent is single-threaded by definition.
