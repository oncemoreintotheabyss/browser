import JSHeap

/// The await dictionary proposal's Promise.allKeyed and allSettledKeyed,
/// which settle a promise of an object keyed like their argument. They share
/// Promise.all's and allSettled's record and element functions, with the
/// keys in the record beside the values.
///
/// Proposal: <https://tc39.es/proposal-await-dictionary/>
extension JSRuntime {
  /// Promise.allKeyed ( promises ).
  static func promiseAllKeyed(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    try runtime.runKeyedCombinator(.all, call)
  }

  /// Promise.allSettledKeyed ( promises ).
  static func promiseAllSettledKeyed(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    try runtime.runKeyedCombinator(.allSettled, call)
  }

  /// The steps both share: NewPromiseCapability, GetPromiseResolve, the
  /// TypeError for a primitive, and PerformPromiseAllKeyed, with an abrupt
  /// completion rejecting the promise.
  private mutating func runKeyedCombinator(_ combinator: PromiseCombinator, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let constructor = call.this
    let capability = try newPromiseCapability(constructor)
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    for value in capability.values { _ = heap.root(value) }
    do throws(JSThrow) {
      let promiseResolve = try getPromiseResolve(constructor)
      _ = heap.root(promiseResolve)
      guard let promises = argument(call, 0).object else {
        throw makeError(.typeError, "The argument must be an object")
      }
      let iteration = CombinatorIteration(
        combinator: combinator, constructor: constructor, promiseResolve: promiseResolve,
        iterator: .object(promises), next: .undefined)
      try performKeyedCombinator(iteration, promises, capability)
    } catch {
      if isInterrupted { throw error }
      _ = try callFunction(capability.reject, this: .undefined, arguments: [error.value])
    }
    return capability.promise
  }

  /// PerformPromiseAllKeyed ( variant, promises, constructor, resultCapability,
  /// promiseResolve ): each own enumerable property's value becomes a promise
  /// whose `then` is given the element's functions.
  private mutating func performKeyedCombinator(
    _ iteration: CombinatorIteration, _ promises: JSObject, _ capability: PromiseCapability
  ) throws(JSThrow) {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    let keys = makeObject(prototype: currentRealm.objectPrototype, slots: .promiseCombinatorKeys)
    _ = heap.root(.object(keys))
    let record = makeCombinatorRecord(capability, keys: .object(keys))
    _ = heap.root(.object(record))
    let current = heap.root(.undefined)
    for key in try ownPropertyKeys(promises) {
      try countStep()
      guard let descriptor = try getOwnProperty(promises, key), descriptor.enumerable == true
      else { continue }
      let value = try getValue(.object(promises), key)
      heap[current] = value
      let keyValue = keyValue(key)
      heap.withInternalSlots(of: keys) { $0.values.append(keyValue) }
      try combineElement(value, iteration, capability, record)
    }
    guard decrementRemaining(record) else { return }
    _ = try settleCombinator(record, CombinatorSlot.resolve)
  }

  /// CreateKeyedPromiseCombinatorResultObject ( entries ): an object with a
  /// null prototype and each key's value.
  mutating func makeKeyedResult(_ keys: JSObject, _ values: [JSValue]) throws(JSThrow) -> JSObject {
    let result = heap.makeObject(prototype: nil)
    let keyValues = heap.internalSlots(of: keys)?.values ?? []
    for (keyValue, value) in zip(keyValues, values) {
      try createDataPropertyOrThrow(result, toPropertyKey(keyValue), value)
    }
    return result
  }
}
