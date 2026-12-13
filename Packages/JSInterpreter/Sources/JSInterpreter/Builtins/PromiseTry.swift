import JSHeap

/// Promise.try (ECMA-262 section 27.2.4.8).
extension JSRuntime {
  /// Promise.try ( callback, ...args ): what calling `callback` returns,
  /// through PromiseResolve with `C` (so a promise of `C` comes back
  /// unwrapped), or a promise of `C` rejected with what it throws.
  ///
  /// ECMA-262 section 27.2.4.8: <https://tc39.es/ecma262/#sec-promise.try>
  static func promiseTry(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    guard call.this.isObject else {
      throw runtime.makeError(.typeError, "Promise.try called on a value that is not an object")
    }
    let arguments = Array(runtime.arguments(call).dropFirst())
    let outcome: Result<JSValue, JSThrow>
    do {
      outcome = .success(
        try runtime.callFunction(runtime.argument(call, 0), this: .undefined, arguments: arguments))
    } catch {
      if runtime.isInterrupted { throw error }
      outcome = .failure(error)
    }
    switch outcome {
    case .success(let result): return try runtime.promiseResolve(call.this, result)
    case .failure(let error): return try runtime.rejectedPromise(call.this, error.value)
    }
  }

  /// A new promise of `constructor`, rejected with `reason`.
  private mutating func rejectedPromise(_ constructor: JSValue, _ reason: JSValue) throws(JSThrow)
    -> JSValue
  {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(reason)
    let capability = try newPromiseCapability(constructor)
    _ = heap.root(capability.promise)
    _ = try callFunction(capability.reject, this: .undefined, arguments: [reason])
    return capability.promise
  }
}
