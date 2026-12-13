import JSHeap

/// CreateAsyncFromSyncIterator and %AsyncFromSyncIteratorPrototype%
/// (ECMA-262 section 27.1.6): a sync iterator seen as an async one, for
/// `for await` and `yield*` over a sync iterable. Each method calls the sync
/// iterator, then settles a promise from its result once the result's value
/// settles. A method never throws: what goes wrong rejects its promise
/// (IfAbruptRejectPromise).
extension JSRuntime {
  mutating func installAsyncFromSyncIteratorPrototype(_ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm[.asyncIteratorPrototype])
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.asyncFromSyncIteratorPrototype] = prototype
    defineMethod(prototype, "next", 1, context, Self.asyncFromSyncIteratorNext)
    defineMethod(prototype, "return", 1, context, Self.asyncFromSyncIteratorReturn)
    defineMethod(prototype, "throw", 1, context, Self.asyncFromSyncIteratorThrow)
  }

  /// CreateAsyncFromSyncIterator ( syncIteratorRecord ), without the record
  /// it returns: the caller reads the new iterator's `next`.
  ///
  /// ECMA-262 section 27.1.6.1: <https://tc39.es/ecma262/#sec-createasyncfromsynciterator>
  mutating func createAsyncFromSyncIterator(_ iterator: JSValue, next: JSValue) -> JSObject {
    makeObject(
      prototype: currentRealm[.asyncFromSyncIteratorPrototype], slots: .asyncFromSyncIterator,
      values: [iterator, next])
  }

  /// %AsyncFromSyncIteratorPrototype%.next ( [ value ] ).
  ///
  /// ECMA-262 section 27.1.6.2.1: <https://tc39.es/ecma262/#sec-%asyncfromsynciteratorprototype%.next>
  static func asyncFromSyncIteratorNext(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    try runtime.settlingAsyncFromSync(call) { runtime, iterator, capability throws(JSThrow) in
      let next = runtime.syncIteratorSlots(call.this)[1]
      let arguments = call.argumentCount > 0 ? [runtime.argument(call, 0)] : []
      let result = try runtime.callFunction(next, this: iterator, arguments: arguments)
      try runtime.asyncFromSyncIteratorContinuation(
        result, capability, iterator, closeOnRejection: true)
    }
  }

  /// %AsyncFromSyncIteratorPrototype%.return ( [ value ] ).
  ///
  /// ECMA-262 section 27.1.6.2.2: <https://tc39.es/ecma262/#sec-%asyncfromsynciteratorprototype%.return>
  static func asyncFromSyncIteratorReturn(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    try runtime.settlingAsyncFromSync(call) { runtime, iterator, capability throws(JSThrow) in
      let method = try runtime.getMethod(iterator, runtime.keys.returnKey)
      let value = runtime.argument(call, 0)
      if method.isUndefined {
        let result = JSValue.object(runtime.iteratorResult(value, done: true))
        _ = try runtime.callFunction(capability.resolve, this: .undefined, arguments: [result])
        return
      }
      let arguments = call.argumentCount > 0 ? [value] : []
      let result = try runtime.callFunction(method, this: iterator, arguments: arguments)
      try runtime.asyncFromSyncIteratorContinuation(
        result, capability, iterator, closeOnRejection: false)
    }
  }

  /// %AsyncFromSyncIteratorPrototype%.throw ( [ value ] ). With no `throw`
  /// method, the sync iterator is closed and the promise rejected with a
  /// TypeError for the broken protocol.
  ///
  /// ECMA-262 section 27.1.6.2.3: <https://tc39.es/ecma262/#sec-%asyncfromsynciteratorprototype%.throw>
  static func asyncFromSyncIteratorThrow(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    try runtime.settlingAsyncFromSync(call) { runtime, iterator, capability throws(JSThrow) in
      let method = try runtime.getMethod(iterator, runtime.heap.propertyKey("throw"))
      if method.isUndefined {
        try runtime.closeSyncIterator(iterator)
        throw runtime.makeError(.typeError, "The iterator does not provide a 'throw' method")
      }
      let result = try runtime.callFunction(
        method, this: iterator, arguments: [runtime.argument(call, 0)])
      try runtime.asyncFromSyncIteratorContinuation(
        result, capability, iterator, closeOnRejection: true)
    }
  }

  /// The steps every method shares: a new %Promise% capability, the sync
  /// iterator, and the method's own steps, whose throw rejects the promise.
  /// Returns the promise.
  private mutating func settlingAsyncFromSync(
    _ call: HostCall,
    _ steps: (inout JSRuntime, JSValue, PromiseCapability) throws(JSThrow) -> Void
  ) throws(JSThrow) -> JSValue {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    let capability = try newPromiseCapability(.object(currentRealm[.promiseConstructor]))
    _ = heap.root(capability.promise)
    _ = heap.root(capability.resolve)
    _ = heap.root(capability.reject)
    let iterator = syncIteratorSlots(call.this)[0]
    do throws(JSThrow) {
      try steps(&self, iterator, capability)
    } catch {
      _ = try callFunction(capability.reject, this: .undefined, arguments: [error.value])
    }
    return capability.promise
  }

  /// [[SyncIteratorRecord]] of `this`: the iterator and its `next`. Only
  /// CreateAsyncFromSyncIterator's objects reach these methods, since no
  /// script can reach the prototype.
  private func syncIteratorSlots(_ this: JSValue) -> [JSValue] {
    guard let object = this.object, hasSlots(this, .asyncFromSyncIterator),
      let slots = heap.internalSlots(of: object)
    else { return [.undefined, .undefined] }
    return slots.values
  }

  /// AsyncFromSyncIteratorContinuation ( result, promiseCapability,
  /// syncIteratorRecord, closeOnRejection ): resolves the capability with
  /// an iterator result once the value settles. When the value rejects and
  /// the iterator is not done, the sync iterator is closed first.
  ///
  /// ECMA-262 section 27.1.6.4: <https://tc39.es/ecma262/#sec-asyncfromsynciteratorcontinuation>
  private mutating func asyncFromSyncIteratorContinuation(
    _ result: JSValue,
    _ capability: PromiseCapability,
    _ iterator: JSValue,
    closeOnRejection: Bool
  ) throws(JSThrow) {
    guard result.isObject else { throw makeError(.typeError, "Iterator result is not an object") }
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(result)
    let done = toBoolean(try getValue(result, keys.done))
    let value = try getValue(result, keys.value)
    let closes = !done && closeOnRejection
    let wrapper: JSValue
    do throws(JSThrow) {
      wrapper = try promiseResolve(.object(currentRealm[.promiseConstructor]), value)
    } catch {
      if closes { closeIteratorAfterThrow(iterator) }
      throw error
    }
    _ = heap.root(wrapper)
    let onFulfilled = JSValue.object(
      makeClosure(.asyncFromSyncIteratorUnwrap, length: 1, data: .boolean(done)))
    _ = heap.root(onFulfilled)
    let onRejected =
      closes
      ? JSValue.object(makeClosure(.asyncFromSyncIteratorClose, length: 1, data: iterator))
      : .undefined
    guard let promise = wrapper.object else { return }
    performPromiseThen(promise, onFulfilled: onFulfilled, onRejected: onRejected, capability)
  }

  /// IteratorClose with a normal completion: `return`'s throw, or a result
  /// that is not an object, is thrown.
  ///
  /// ECMA-262 section 7.4.11: <https://tc39.es/ecma262/#sec-iteratorclose>
  private mutating func closeSyncIterator(_ iterator: JSValue) throws(JSThrow) {
    let method = try getMethod(iterator, keys.returnKey)
    if method.isUndefined { return }
    let result = try callFunction(method, this: iterator, arguments: [])
    guard result.isObject else { throw makeError(.typeError, "Iterator result is not an object") }
  }

  /// The closure AsyncFromSyncIteratorContinuation fulfills with: the
  /// settled value in an iterator result, `done` as it captured.
  static func asyncFromSyncIteratorUnwrap(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    .object(runtime.iteratorResult(runtime.argument(call, 0), done: call.data == .true))
  }

  /// The closure AsyncFromSyncIteratorContinuation rejects with: closes the
  /// sync iterator it captured, then rethrows the reason.
  static func asyncFromSyncIteratorClose(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    runtime.closeIteratorAfterThrow(call.data)
    throw JSThrow(runtime.argument(call, 0))
  }
}
