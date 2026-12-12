import JSHeap

/// Promise.prototype.finally and the functions it makes (ECMA-262 section
/// 27.2.5.3). Then Finally and Catch Finally capture a record with
/// onFinally in `values[0]` and the constructor in `values[1]`; a value
/// thunk and a thrower capture their value as their data.
extension JSRuntime {
  /// Promise.prototype.finally ( onFinally ).
  ///
  /// ECMA-262 section 27.2.5.3: <https://tc39.es/ecma262/#sec-promise.prototype.finally>
  static func promiseFinally(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard let promise = call.this.object else {
      throw runtime.makeError(
        .typeError, "Promise.prototype.finally called on a value that is not an object")
    }
    let constructor = try runtime.speciesConstructor(
      promise, default: runtime.currentRealm[.promiseConstructor])
    let onFinally = runtime.argument(call, 0)
    var thenFinally = onFinally
    var catchFinally = onFinally
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    if runtime.heap.isCallable(onFinally) {
      let record = runtime.makeObject(
        prototype: runtime.currentRealm.objectPrototype, slots: .promiseFinally,
        values: [onFinally, constructor])
      thenFinally = .object(
        runtime.makeClosure(.promiseThenFinally, length: 1, data: .object(record)))
      catchFinally = .object(
        runtime.makeClosure(.promiseCatchFinally, length: 1, data: .object(record)))
      _ = runtime.heap.root(thenFinally)
      _ = runtime.heap.root(catchFinally)
    }
    let then = try runtime.get(promise, runtime.keys.then, receiver: call.this)
    return try runtime.callFunction(then, this: call.this, arguments: [thenFinally, catchFinally])
  }

  /// Then Finally Functions: calls onFinally, then returns its result's
  /// promise, fulfilled with the original value.
  static func promiseThenFinally(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    try runtime.finallyReaction(call, .promiseValueThunk)
  }

  /// Catch Finally Functions: calls onFinally, then returns its result's
  /// promise, rejected with the original reason.
  static func promiseCatchFinally(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    try runtime.finallyReaction(call, .promiseThrower)
  }

  /// The steps Then Finally and Catch Finally share: call onFinally,
  /// PromiseResolve its result with the constructor, and Invoke its `then`
  /// with a closure that returns or throws the original outcome.
  private mutating func finallyReaction(_ call: HostCall, _ settle: BuiltinClosure)
    throws(JSThrow) -> JSValue
  {
    guard let record = call.data.object, let values = heap.internalSlots(of: record)?.values else {
      return .undefined
    }
    let result = try callFunction(values[0], this: .undefined, arguments: [])
    let promise = try promiseResolve(values[1], result)
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(promise)
    let closure = JSValue.object(makeClosure(settle, length: 0, data: argument(call, 0)))
    _ = heap.root(closure)
    let then = try getValue(promise, keys.then)
    return try callFunction(then, this: promise, arguments: [closure])
  }

  /// A value thunk: returns the value it captured.
  static func promiseValueThunk(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    call.data
  }

  /// A thrower: throws the reason it captured.
  static func promiseThrower(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    throw JSThrow(call.data)
  }
}
