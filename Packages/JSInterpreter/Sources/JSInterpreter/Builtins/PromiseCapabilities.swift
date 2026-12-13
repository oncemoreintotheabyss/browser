import JSHeap

/// NewPromiseCapability, PromiseResolve, and PerformPromiseThen: the
/// operations every promise built-in, and later Await, goes through.
extension JSRuntime {
  /// NewPromiseCapability ( C ). The executor's record has [[Resolve]] in
  /// `values[0]` and [[Reject]] in `values[1]`.
  ///
  /// ECMA-262 section 27.2.1.5: <https://tc39.es/ecma262/#sec-newpromisecapability>
  mutating func newPromiseCapability(_ constructor: JSValue) throws(JSThrow) -> PromiseCapability {
    guard heap.isConstructor(constructor) else {
      throw makeError(.typeError, "\(describeForError(constructor)) is not a constructor")
    }
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    let record = makeObject(
      prototype: currentRealm.objectPrototype, slots: .promiseCapability,
      values: [.undefined, .undefined])
    _ = heap.root(.object(record))
    let executor = makeClosure(.promiseCapabilityExecutor, length: 2, data: .object(record))
    let promise = try constructFunction(constructor, arguments: [.object(executor)])
    let values = heap.internalSlots(of: record)?.values ?? [.undefined, .undefined]
    guard heap.isCallable(values[0]) else {
      throw makeError(.typeError, "The promise's resolve function is not callable")
    }
    guard heap.isCallable(values[1]) else {
      throw makeError(.typeError, "The promise's reject function is not callable")
    }
    return PromiseCapability(promise: promise, resolve: values[0], reject: values[1])
  }

  /// GetCapabilitiesExecutor Functions.
  ///
  /// ECMA-262 section 27.2.1.5.1: <https://tc39.es/ecma262/#sec-getcapabilitiesexecutor-functions>
  static func promiseCapabilityExecutor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    guard let record = call.data.object,
      let values = runtime.heap.internalSlots(of: record)?.values
    else { return .undefined }
    if !values[0].isUndefined {
      throw runtime.makeError(.typeError, "The promise's resolve function is already set")
    }
    if !values[1].isUndefined {
      throw runtime.makeError(.typeError, "The promise's reject function is already set")
    }
    let resolve = runtime.argument(call, 0)
    let reject = runtime.argument(call, 1)
    runtime.heap.withInternalSlots(of: record) { $0.values = [resolve, reject] }
    return .undefined
  }

  /// PromiseResolve ( C, x ): `x` itself if it is a promise made by `C`,
  /// else a new promise of `C` resolved with it.
  ///
  /// ECMA-262 section 27.2.4.7.1: <https://tc39.es/ecma262/#sec-promise-resolve>
  mutating func promiseResolve(_ constructor: JSValue, _ value: JSValue) throws(JSThrow) -> JSValue
  {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(constructor)
    _ = heap.root(value)
    if let promise = value.object, isPromise(value) {
      let valueConstructor = try get(promise, keys.constructor, receiver: value)
      if heap.sameValue(valueConstructor, constructor) { return value }
    }
    let capability = try newPromiseCapability(constructor)
    _ = heap.root(capability.promise)
    _ = try callFunction(capability.resolve, this: .undefined, arguments: [value])
    return capability.promise
  }

  /// PerformPromiseThen ( promise, onFulfilled, onRejected [ ,
  /// resultCapability ] ): adds the reactions to a pending promise, or
  /// queues the one that applies to a settled one. Returns the capability's
  /// promise.
  ///
  /// ECMA-262 section 27.2.5.4.1: <https://tc39.es/ecma262/#sec-performpromisethen>
  @discardableResult
  mutating func performPromiseThen(
    _ promise: JSObject,
    onFulfilled: JSValue,
    onRejected: JSValue,
    _ capability: PromiseCapability = .none
  ) -> JSValue {
    let pair = PromiseReactionPair(
      capability: capability,
      onFulfilled: heap.isCallable(onFulfilled) ? onFulfilled : .undefined,
      onRejected: heap.isCallable(onRejected) ? onRejected : .undefined)
    guard let values = heap.internalSlots(of: promise)?.values else { return capability.promise }
    let result = values[PromiseSlot.result]
    switch promiseState(promise) {
    case .pending:
      heap.withInternalSlots(of: promise) { $0.values.append(contentsOf: pair.values) }
    case .fulfilled:
      enqueuePromiseJob(
        makeReactionJob(capability, handler: pair.onFulfilled, isRejection: false, result))
    case .rejected:
      trackRejection(promise, .handle)
      enqueuePromiseJob(
        makeReactionJob(capability, handler: pair.onRejected, isRejection: true, result))
    }
    heap.withInternalSlots(of: promise) { $0.values[PromiseSlot.isHandled] = .boolean(true) }
    return capability.promise
  }
}
