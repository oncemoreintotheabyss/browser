import JSHeap

/// A Waiter Record that `Atomics.waitAsync` put in the waiter list of a
/// location: the shared buffer and byte index it waits on, and the promise
/// `Atomics.notify` settles. Both stay rooted while it waits.
///
/// ECMA-262 section 25.4.3.5: <https://tc39.es/ecma262/#sec-waiterlist-records>
struct AtomicsWaiter {
  let buffer: PersistentRoot
  let byteIndex: Int
  let promise: PersistentRoot
}
