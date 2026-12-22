import JSHeap

/// The Promise constructor and Promise.prototype (ECMA-262 section 27.2).
extension JSRuntime {
  mutating func installPromiseBuiltins(_ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.promisePrototype] = prototype
    let promise = defineConstructor(
      "Promise", 1, prototype: prototype, context, Self.promiseConstructor)
    context.realm.intrinsics[.promiseConstructor] = promise
    defineMethod(promise, "all", 1, context, Self.promiseAll)
    defineMethod(promise, "allKeyed", 1, context, Self.promiseAllKeyed)
    defineMethod(promise, "allSettled", 1, context, Self.promiseAllSettled)
    defineMethod(promise, "allSettledKeyed", 1, context, Self.promiseAllSettledKeyed)
    defineMethod(promise, "any", 1, context, Self.promiseAny)
    defineMethod(promise, "race", 1, context, Self.promiseRace)
    defineMethod(promise, "reject", 1, context, Self.promiseReject)
    defineMethod(promise, "resolve", 1, context, Self.promiseResolveStatic)
    defineMethod(promise, "try", 1, context, Self.promiseTry)
    defineMethod(promise, "withResolvers", 0, context, Self.promiseWithResolvers)
    defineGetter(
      promise, key: .symbol(symbols.species), name: "[Symbol.species]", context, Self.returnThis)
    defineMethod(prototype, "catch", 1, context, Self.promiseCatch)
    defineMethod(prototype, "finally", 1, context, Self.promiseFinally)
    defineMethod(prototype, "then", 2, context, Self.promiseThen)
    defineToStringTag(prototype, "Promise")
  }

  /// Promise ( executor ).
  ///
  /// ECMA-262 section 27.2.3.1: <https://tc39.es/ecma262/#sec-promise-executor>
  static func promiseConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor Promise requires 'new'")
    }
    let executor = try runtime.callableArgument(call, 0, "Promise")
    let prototype = try runtime.prototype(from: call.newTarget) { $0[.promisePrototype] }
    let promise = runtime.makePromise(prototype: prototype)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(.object(promise))
    let (resolve, reject) = runtime.createResolvingFunctions(promise)
    _ = runtime.heap.root(resolve)
    _ = runtime.heap.root(reject)
    do {
      _ = try runtime.callFunction(executor, this: .undefined, arguments: [resolve, reject])
    } catch {
      if runtime.isInterrupted { throw error }
      _ = try runtime.callFunction(reject, this: .undefined, arguments: [error.value])
    }
    return .object(promise)
  }

  /// Promise.reject ( r ).
  ///
  /// ECMA-262 section 27.2.4.6: <https://tc39.es/ecma262/#sec-promise.reject>
  static func promiseReject(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let capability = try runtime.newPromiseCapability(call.this)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(capability.promise)
    _ = try runtime.callFunction(
      capability.reject, this: .undefined, arguments: [runtime.argument(call, 0)])
    return capability.promise
  }

  /// Promise.resolve ( x ).
  ///
  /// ECMA-262 section 27.2.4.7: <https://tc39.es/ecma262/#sec-promise.resolve>
  static func promiseResolveStatic(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard call.this.isObject else {
      throw runtime.makeError(.typeError, "Promise.resolve called on a value that is not an object")
    }
    return try runtime.promiseResolve(call.this, runtime.argument(call, 0))
  }

  /// Promise.prototype.catch ( onRejected ): Invoke ( promise, "then", «
  /// undefined, onRejected » ).
  ///
  /// ECMA-262 section 27.2.5.1: <https://tc39.es/ecma262/#sec-promise.prototype.catch>
  static func promiseCatch(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let then = try runtime.getValue(call.this, runtime.keys.then)
    return try runtime.callFunction(
      then, this: call.this, arguments: [.undefined, runtime.argument(call, 0)])
  }

  /// Promise.prototype.then ( onFulfilled, onRejected ).
  ///
  /// ECMA-262 section 27.2.5.4: <https://tc39.es/ecma262/#sec-promise.prototype.then>
  static func promiseThen(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    guard let promise = call.this.object, runtime.isPromise(call.this) else {
      throw runtime.makeError(.typeError, "Promise.prototype.then called on a non-promise")
    }
    let constructor = try runtime.speciesConstructor(
      promise, default: runtime.currentRealm[.promiseConstructor])
    let capability = try runtime.newPromiseCapability(constructor)
    return runtime.performPromiseThen(
      promise, onFulfilled: runtime.argument(call, 0), onRejected: runtime.argument(call, 1),
      capability)
  }
}
