import JSHeap

/// An `Atomics.waitAsync` waiter of this agent: the Waiter Record in its
/// block's waiter list (`shared`), the block, the promise its settling
/// fulfills, and when its timeout is due (nil for none). The promise stays
/// rooted while it waits.
///
/// ECMA-262 section 25.4.3.5: <https://tc39.es/ecma262/#sec-waiterlist-records>
struct AtomicsWaiter {
  let shared: SharedWaiter
  let block: SharedDataBlock
  let promise: PersistentRoot
  let deadline: ContinuousClock.Instant?
}
