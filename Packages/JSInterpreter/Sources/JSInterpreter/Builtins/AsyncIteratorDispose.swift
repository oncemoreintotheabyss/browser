import JSHeap

/// %AsyncIteratorPrototype% [ @@asyncDispose ] (explicit resource
/// management): an async iterator disposes of itself by calling its
/// `return` method, if it has one.
extension JSRuntime {
  /// %AsyncIteratorPrototype% [ %Symbol.asyncDispose% ] ( ): calls
  /// `this.return()` if there is one, and returns a promise
  /// resolved with undefined once its result settles, or rejected with what
  /// it threw or rejected with.
  ///
  /// ECMA-262 section 27.1.3.1: <https://tc39.es/ecma262/#sec-%asynciteratorprototype%-%symbol.asyncdispose%>
  static func asyncIteratorDispose(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let constructor = JSValue.object(runtime.currentRealm[.promiseConstructor])
    let capability = try runtime.newPromiseCapability(constructor)
    for value in capability.values { _ = runtime.heap.root(value) }
    do throws(JSThrow) {
      try runtime.disposeAsyncIterator(call.this, settling: capability)
    } catch {
      _ = try runtime.callFunction(capability.reject, this: .undefined, arguments: [error.value])
    }
    return capability.promise
  }

  /// Steps 3 to 6: settles the capability through `return`'s result, or
  /// with undefined if there is no `return`.
  private mutating func disposeAsyncIterator(
    _ iterator: JSValue,
    settling capability: PromiseCapability
  ) throws(JSThrow) {
    let method = try getMethod(iterator, keys.returnKey)
    if method.isUndefined {
      _ = try callFunction(capability.resolve, this: .undefined, arguments: [.undefined])
      return
    }
    let result = try callFunction(method, this: iterator, arguments: [])
    _ = heap.root(result)
    let constructor = JSValue.object(currentRealm[.promiseConstructor])
    guard let wrapper = try promiseResolve(constructor, result).object else { return }
    _ = heap.root(.object(wrapper))
    let unwrap = makeClosure(.promiseValueThunk, length: 1, data: .undefined)
    performPromiseThen(wrapper, onFulfilled: .object(unwrap), onRejected: .undefined, capability)
  }
}
