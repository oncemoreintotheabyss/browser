import JSHeap

/// Settling promises: the resolving functions, FulfillPromise,
/// RejectPromise, and TriggerPromiseReactions (ECMA-262 section 27.2.1).
extension JSRuntime {
  /// CreateResolvingFunctions ( promise ): `resolve` and `reject`, sharing
  /// one record with [[Promise]] in `values[0]` and [[AlreadyResolved]] in
  /// `values[1]`.
  ///
  /// ECMA-262 section 27.2.1.3: <https://tc39.es/ecma262/#sec-createresolvingfunctions>
  mutating func createResolvingFunctions(_ promise: JSObject) -> (resolve: JSValue, reject: JSValue)
  {
    let record = makeObject(
      prototype: currentRealm.objectPrototype, slots: .promiseResolvingFunctions,
      values: [.object(promise), .boolean(false)])
    let resolve = makeClosure(.promiseResolve, length: 1, data: .object(record))
    let reject = makeClosure(.promiseReject, length: 1, data: .object(record))
    return (.object(resolve), .object(reject))
  }

  /// The promise a resolving function settles, or nil if it or its partner
  /// has already been called; marks them both called.
  private mutating func claimResolvingFunctions(_ call: HostCall) -> JSObject? {
    guard let record = call.data.object,
      let values = heap.internalSlots(of: record)?.values,
      values[1].boolean == false, let promise = values[0].object
    else { return nil }
    heap.withInternalSlots(of: record) { $0.values[1] = .boolean(true) }
    return promise
  }

  /// Promise Reject Functions.
  ///
  /// ECMA-262 section 27.2.1.3.1: <https://tc39.es/ecma262/#sec-promise-reject-functions>
  static func promiseRejectFunction(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard let promise = runtime.claimResolvingFunctions(call) else { return .undefined }
    runtime.rejectPromise(promise, runtime.argument(call, 0))
    return .undefined
  }

  /// Promise Resolve Functions.
  ///
  /// ECMA-262 section 27.2.1.3.2: <https://tc39.es/ecma262/#sec-promise-resolve-functions>
  static func promiseResolveFunction(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard let promise = runtime.claimResolvingFunctions(call) else { return .undefined }
    try runtime.resolvePromise(promise, with: runtime.argument(call, 0))
    return .undefined
  }

  /// Steps 7 to 16 of a promise resolve function: reject on itself, fulfill
  /// with a non-thenable, and queue a job to adopt a thenable. Throws only
  /// when the step limit stops a `then` getter.
  mutating func resolvePromise(_ promise: JSObject, with resolution: JSValue) throws(JSThrow) {
    if resolution == .object(promise) {
      let error = makeError(.typeError, "A promise cannot be resolved with itself")
      rejectPromise(promise, error.value)
      return
    }
    guard let thenable = resolution.object else {
      fulfillPromise(promise, resolution)
      return
    }
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(.object(promise))
    let then: JSValue
    do {
      then = try get(thenable, keys.then, receiver: resolution)
    } catch {
      if isInterrupted { throw error }
      rejectPromise(promise, error.value)
      return
    }
    guard heap.isCallable(then) else {
      fulfillPromise(promise, resolution)
      return
    }
    enqueuePromiseJob(makeResolveThenableJob(promise, thenable: resolution, then: then))
  }

  /// FulfillPromise ( promise, value ).
  ///
  /// ECMA-262 section 27.2.1.4: <https://tc39.es/ecma262/#sec-fulfillpromise>
  mutating func fulfillPromise(_ promise: JSObject, _ value: JSValue) {
    settlePromise(promise, .fulfilled, value)
  }

  /// RejectPromise ( promise, reason ).
  ///
  /// ECMA-262 section 27.2.1.7: <https://tc39.es/ecma262/#sec-rejectpromise>
  mutating func rejectPromise(_ promise: JSObject, _ reason: JSValue) {
    trackRejection(promise, .reject)
    settlePromise(promise, .rejected, reason)
  }

  /// Sets the state and result, empties the reactions, and queues a job for
  /// each (TriggerPromiseReactions) in the order they were added.
  ///
  /// ECMA-262 section 27.2.1.8: <https://tc39.es/ecma262/#sec-triggerpromisereactions>
  private mutating func settlePromise(_ promise: JSObject, _ state: PromiseState, _ result: JSValue)
  {
    let reactions: [JSValue] =
      heap.withInternalSlots(of: promise) { slots -> [JSValue] in
        let reactions = slots.values[PromiseSlot.reactions...]
        slots.values.removeSubrange(PromiseSlot.reactions...)
        slots.values[PromiseSlot.state] = .number(state.rawValue)
        slots.values[PromiseSlot.result] = result
        return Array(reactions)
      } ?? []
    for start in stride(from: 0, to: reactions.count, by: PromiseReactionPair.width) {
      let pair = PromiseReactionPair(reactions[start..<start + PromiseReactionPair.width])
      let handler = state == .fulfilled ? pair.onFulfilled : pair.onRejected
      enqueuePromiseJob(
        makeReactionJob(pair.capability, handler: handler, isRejection: state == .rejected, result))
    }
  }
}
