import JSHeap

/// `Atomics.waitAsync` and the waiter lists `Atomics.notify` takes from.
extension JSRuntime {
  /// Atomics.waitAsync ( typedArray, index, value, timeout ): DoWait in
  /// async mode. A result object whose `async` is false and whose `value`
  /// is "not-equal", or "timed-out" for a zero timeout; otherwise `async`
  /// is true and `value` a promise that `Atomics.notify` settles with
  /// "ok", or a timeout job with "timed-out" (`runDueTimeoutJobs`).
  ///
  /// ECMA-262 section 25.4.14: <https://tc39.es/ecma262/#sec-atomics.waitasync>
  static func atomicsWaitAsync(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let (typedArray, byteIndex) = try runtime.validateWait(call, "Atomics.waitAsync")
    let expected = try runtime.atomicOperandBits(runtime.argument(call, 2), typedArray)
    let milliseconds = try runtime.waitTimeout(runtime.argument(call, 3))
    guard let view = runtime.heap.typedArrayView(of: typedArray),
      let block = runtime.heap.arrayBufferData(of: view.buffer)?.sharedBlock
    else { return .undefined }
    let waiter = SharedWaiter(byteIndex: byteIndex)
    let immediate = block.withCriticalSection { section -> String? in
      if view.elementType.loadBits(from: section.bytes, at: byteIndex) != expected {
        return "not-equal"
      }
      if milliseconds == 0 { return "timed-out" }
      section.waiters.append(waiter)
      return nil
    }
    if let immediate {
      return try runtime.waitResult(isAsync: false, .string(runtime.heap.makeString(immediate)))
    }
    let promise = runtime.makePromise(prototype: runtime.currentRealm[.promisePrototype])
    runtime.atomicsWaiters.append(
      AtomicsWaiter(
        shared: waiter,
        block: block,
        promise: runtime.heap.makePersistentRoot(.object(promise)),
        deadline: runtime.timeoutDeadline(afterMilliseconds: milliseconds)))
    return try runtime.waitResult(isAsync: true, .object(promise))
  }

  /// Whether an `Atomics.waitAsync` promise of this agent is still waiting
  /// for a notify, which another agent may send, or for its timeout.
  public var isWaitingAsync: Bool {
    !atomicsWaiters.isEmpty
  }

  /// DoWait's result object in async mode: `async` and `value`.
  private mutating func waitResult(isAsync: Bool, _ value: JSValue) throws(JSThrow) -> JSValue {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(value)
    let result = heap.makeObject(prototype: currentRealm.objectPrototype)
    _ = heap.root(.object(result))
    try createDataPropertyOrThrow(result, heap.propertyKey("async"), .boolean(isAsync))
    try createDataPropertyOrThrow(result, heap.propertyKey("value"), value)
    return .object(result)
  }

  /// RemoveWaiters and NotifyWaiter: takes up to `limit` waiters on the
  /// location from the block's list, oldest first and of any agent, marks
  /// them notified, and wakes the agents suspended in `Atomics.wait`. This
  /// agent's own `Atomics.waitAsync` promises are fulfilled with "ok" at
  /// once; another agent's when it next runs its timeout jobs. Returns how
  /// many it took.
  ///
  /// ECMA-262 section 25.4.3.12: <https://tc39.es/ecma262/#sec-removewaiters>
  mutating func notifyWaiters(in block: SharedDataBlock, at byteIndex: Int, limit: Double)
    -> Int
  {
    let woken = block.withCriticalSection { section in
      var woken: [SharedWaiter] = []
      var waiting: [SharedWaiter] = []
      for waiter in section.waiters {
        if waiter.byteIndex == byteIndex, Double(woken.count) < limit {
          waiter.isNotified = true
          woken.append(waiter)
        } else {
          waiting.append(waiter)
        }
      }
      section.waiters = waiting
      section.wakeWaiters()
      return woken
    }
    let mine = atomicsWaiters.filter { waiter in woken.contains { $0 === waiter.shared } }
    atomicsWaiters.removeAll { waiter in woken.contains { $0 === waiter.shared } }
    settle(mine, "ok")
    return woken.count
  }

  /// The jobs NotifyWaiter queued in this agent from other agents, and the
  /// timeout jobs of `Atomics.waitAsync` due by `now`: a waiter another
  /// agent notified is fulfilled with "ok"; one still in its list when its
  /// timeout is due leaves it and is fulfilled with "timed-out".
  ///
  /// ECMA-262 section 25.4.3.14: <https://tc39.es/ecma262/#sec-dowait>
  mutating func timeOutWaiters(dueBy now: ContinuousClock.Instant) {
    var notified: [AtomicsWaiter] = []
    var timedOut: [AtomicsWaiter] = []
    var waiting: [AtomicsWaiter] = []
    for waiter in atomicsWaiters {
      let isDue = waiter.deadline.map { $0 <= now } ?? false
      let isNotified = waiter.block.withCriticalSection { section in
        if !waiter.shared.isNotified, isDue {
          section.waiters.removeAll { $0 === waiter.shared }
        }
        return waiter.shared.isNotified
      }
      if isNotified {
        notified.append(waiter)
      } else if isDue {
        timedOut.append(waiter)
      } else {
        waiting.append(waiter)
      }
    }
    atomicsWaiters = waiting
    settle(notified, "ok")
    settle(timedOut, "timed-out")
  }

  /// Fulfills the waiters' promises with `result` and lets go of them.
  private mutating func settle(_ waiters: [AtomicsWaiter], _ result: String) {
    for waiter in waiters {
      if let promise = heap.value(of: waiter.promise).object {
        fulfillPromise(promise, .string(heap.makeString(result)))
      }
      heap.releasePersistentRoot(waiter.promise)
    }
  }
}
