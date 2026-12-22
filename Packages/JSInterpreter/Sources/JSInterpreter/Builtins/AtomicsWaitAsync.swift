import JSHeap

/// `Atomics.waitAsync` and the waiter lists `Atomics.notify` takes from.
extension JSRuntime {
  /// Atomics.waitAsync ( typedArray, index, value, timeout ): DoWait in
  /// async mode. A result object whose `async` is false and whose `value`
  /// is "not-equal", or "timed-out" for a zero timeout; otherwise `async`
  /// is true and `value` a promise that `Atomics.notify` settles with
  /// "ok". A timeout never settles it yet: the runtime has no timeout jobs.
  ///
  /// ECMA-262 section 25.4.14: <https://tc39.es/ecma262/#sec-atomics.waitasync>
  static func atomicsWaitAsync(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let (typedArray, byteIndex) = try runtime.validateWait(call, "Atomics.waitAsync")
    let expected = try runtime.atomicOperandBits(runtime.argument(call, 2), typedArray)
    let milliseconds = try runtime.waitTimeout(runtime.argument(call, 3))
    if runtime.atomicLoadBits(typedArray, byteIndex) != expected {
      return try runtime.waitResult(isAsync: false, .string(runtime.heap.makeString("not-equal")))
    }
    if milliseconds == 0 {
      return try runtime.waitResult(isAsync: false, .string(runtime.heap.makeString("timed-out")))
    }
    guard let buffer = runtime.heap.typedArrayView(of: typedArray)?.buffer else {
      return .undefined
    }
    let promise = runtime.makePromise(prototype: runtime.currentRealm[.promisePrototype])
    runtime.atomicsWaiters.append(
      AtomicsWaiter(
        buffer: runtime.heap.makePersistentRoot(.object(buffer)),
        byteIndex: byteIndex,
        promise: runtime.heap.makePersistentRoot(.object(promise))))
    return try runtime.waitResult(isAsync: true, .object(promise))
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
  /// location from its list, oldest first, and fulfills each one's promise
  /// with "ok" at once (the runtime has no generic jobs to do it in).
  /// Returns how many it took.
  ///
  /// ECMA-262 section 25.4.3.12: <https://tc39.es/ecma262/#sec-removewaiters>
  mutating func notifyWaiters(on buffer: JSObject, at byteIndex: Int, limit: Double) -> Int {
    var woken: [AtomicsWaiter] = []
    var waiting: [AtomicsWaiter] = []
    for waiter in atomicsWaiters {
      let isHere = waiter.byteIndex == byteIndex && heap.value(of: waiter.buffer).object == buffer
      if isHere, Double(woken.count) < limit {
        woken.append(waiter)
      } else {
        waiting.append(waiter)
      }
    }
    atomicsWaiters = waiting
    for waiter in woken {
      if let promise = heap.value(of: waiter.promise).object {
        fulfillPromise(promise, .string(heap.makeString("ok")))
      }
      heap.releasePersistentRoot(waiter.buffer)
      heap.releasePersistentRoot(waiter.promise)
    }
    return woken.count
  }
}
