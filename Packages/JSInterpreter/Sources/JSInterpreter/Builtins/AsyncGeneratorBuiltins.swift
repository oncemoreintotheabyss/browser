import JSHeap

/// %AsyncIteratorPrototype% and %AsyncGeneratorPrototype% (ECMA-262
/// sections 27.1.3 and 27.6.1): `next`, `return`, and `throw` each queue a
/// request and return its promise, and run the generator when it is
/// suspended.
extension JSRuntime {
  mutating func installAsyncGeneratorBuiltins(_ context: inout RealmContext) {
    let iterator = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(iterator))
    context.realm.intrinsics[.asyncIteratorPrototype] = iterator
    defineMethod(iterator, symbol: symbols.asyncDispose, 0, context, Self.asyncIteratorDispose)
    defineMethod(iterator, symbol: symbols.asyncIterator, 0, context, Self.returnThis)
    let prototype = heap.makeObject(prototype: iterator)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.asyncGeneratorPrototype] = prototype
    defineMethod(prototype, "next", 1, context, Self.asyncGeneratorNext)
    defineMethod(prototype, "return", 1, context, Self.asyncGeneratorReturn)
    defineMethod(prototype, "throw", 1, context, Self.asyncGeneratorThrow)
    defineToStringTag(prototype, "AsyncGenerator")
  }

  /// AsyncGenerator.prototype.next ( value ).
  ///
  /// ECMA-262 section 27.6.1.2: <https://tc39.es/ecma262/#sec-asyncgenerator-prototype-next>
  static func asyncGeneratorNext(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    // The request leaves the queue when it completes, maybe before the
    // generator stops running, so the promise is kept alive here.
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let promise = runtime.makePromise(prototype: runtime.currentRealm[.promisePrototype])
    _ = runtime.heap.root(.object(promise))
    guard let generator = runtime.validAsyncGenerator(call.this, rejecting: promise) else {
      return .object(promise)
    }
    let state = runtime.generatorState(of: generator)
    if state == .completed {
      let result = runtime.iteratorResult(.undefined, done: true)
      try runtime.resolvePromise(promise, with: .object(result))
      return .object(promise)
    }
    let value = runtime.argument(call, 0)
    runtime.enqueue(AsyncGeneratorRequest(mode: .next, value: value, promise: promise), generator)
    if state == .suspendedStart || state == .suspendedYield {
      try runtime.resumeAsyncGenerator(
        generator, with: .next, value, wasStarted: state == .suspendedYield)
    }
    return .object(promise)
  }

  /// AsyncGenerator.prototype.return ( value ).
  ///
  /// ECMA-262 section 27.6.1.3: <https://tc39.es/ecma262/#sec-asyncgenerator-prototype-return>
  static func asyncGeneratorReturn(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    // The request leaves the queue when it completes, maybe before the
    // generator stops running, so the promise is kept alive here.
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let promise = runtime.makePromise(prototype: runtime.currentRealm[.promisePrototype])
    _ = runtime.heap.root(.object(promise))
    guard let generator = runtime.validAsyncGenerator(call.this, rejecting: promise) else {
      return .object(promise)
    }
    let value = runtime.argument(call, 0)
    runtime.enqueue(
      AsyncGeneratorRequest(mode: .return, value: value, promise: promise), generator)
    switch runtime.generatorState(of: generator) {
    case .suspendedStart, .completed:
      runtime.setGeneratorState(generator, .drainingQueue)
      try runtime.asyncGeneratorAwaitReturn(generator)
    case .suspendedYield:
      try runtime.resumeAsyncGenerator(generator, with: .return, value, wasStarted: true)
    default: break
    }
    return .object(promise)
  }

  /// AsyncGenerator.prototype.throw ( exception ).
  ///
  /// ECMA-262 section 27.6.1.4: <https://tc39.es/ecma262/#sec-asyncgenerator-prototype-throw>
  static func asyncGeneratorThrow(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    // The request leaves the queue when it completes, maybe before the
    // generator stops running, so the promise is kept alive here.
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let promise = runtime.makePromise(prototype: runtime.currentRealm[.promisePrototype])
    _ = runtime.heap.root(.object(promise))
    guard let generator = runtime.validAsyncGenerator(call.this, rejecting: promise) else {
      return .object(promise)
    }
    let exception = runtime.argument(call, 0)
    var state = runtime.generatorState(of: generator)
    if state == .suspendedStart {
      runtime.setGeneratorState(generator, .completed)
      state = .completed
    }
    if state == .completed {
      runtime.rejectPromise(promise, exception)
      return .object(promise)
    }
    runtime.enqueue(
      AsyncGeneratorRequest(mode: .throw, value: exception, promise: promise), generator)
    if state == .suspendedYield {
      try runtime.resumeAsyncGenerator(generator, with: .throw, exception, wasStarted: true)
    }
    return .object(promise)
  }

  /// AsyncGeneratorValidate, with IfAbruptRejectPromise: the generator, or
  /// nil after rejecting the promise with a TypeError.
  ///
  /// ECMA-262 section 27.6.3.2: <https://tc39.es/ecma262/#sec-asyncgeneratorvalidate>
  private mutating func validAsyncGenerator(_ value: JSValue, rejecting promise: JSObject)
    -> JSObject?
  {
    if let generator = value.object, hasSlots(value, .asyncGenerator) { return generator }
    rejectPromise(promise, makeError(.typeError, "Not an async generator").value)
    return nil
  }
}
