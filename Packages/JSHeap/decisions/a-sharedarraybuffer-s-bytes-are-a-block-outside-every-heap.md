# A SharedArrayBuffer's bytes are a block outside every heap behind a lock

A SharedArrayBuffer's `ArrayBufferData` holds a `SharedDataBlock`, a class with the bytes and the block's Atomics waiter list, guarded by one `NSCondition`.
Each agent's heap has its own SharedArrayBuffer object over the same block, so a heap is still owned by one agent and never shared.
`ArrayBufferData.bytes` keeps its shape: for a shared buffer each read and each in-place change of it is one critical section, so the interpreter's typed array and DataView code is unchanged.
An Atomics read-modify-write takes `withCriticalSection` to hold the lock across its read and its write.
The waiters are in the block because `Atomics.wait` must compare the value and join the list in the same critical section a store or a notify would enter.
Rejected: raw memory with hardware atomics, because Swift's `[UInt8]` copy-on-write is not safe to share without a lock and every byte access in the interpreter would change.
Rejected: one lock for all blocks, because unrelated buffers in different tests would contend.
A plain read or write is atomic too, stronger than the memory model needs; nothing in test262 can see the difference.
