import JSHeap

/// AsyncDisposableStack objects (ECMA-262 section 27.4).
extension JSRuntime {
  mutating func installAsyncDisposableStackBuiltins(_ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.asyncDisposableStackPrototype] = prototype
    defineConstructor(
      "AsyncDisposableStack", 0, prototype: prototype, context,
      Self.asyncDisposableStackConstructor)
    defineMethod(prototype, "adopt", 2, context, Self.asyncDisposableStackAdopt)
    defineMethod(prototype, "defer", 1, context, Self.asyncDisposableStackDefer)
    let disposeAsync = defineMethod(
      prototype, "disposeAsync", 0, context, Self.asyncDisposableStackDisposeAsync)
    defineGetter(
      prototype, key: heap.propertyKey("disposed"), name: "disposed", context,
      Self.asyncDisposableStackDisposed)
    defineMethod(prototype, "move", 0, context, Self.asyncDisposableStackMove)
    defineMethod(prototype, "use", 1, context, Self.asyncDisposableStackUse)
    defineBuiltinProperty(prototype, .symbol(symbols.asyncDispose), .object(disposeAsync))
    defineToStringTag(prototype, "AsyncDisposableStack")
  }

  /// AsyncDisposableStack ( ).
  ///
  /// ECMA-262 section 27.4.1.1: <https://tc39.es/ecma262/#sec-asyncdisposablestack>
  static func asyncDisposableStackConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor AsyncDisposableStack requires 'new'")
    }
    let prototype = try runtime.prototype(from: call.newTarget) {
      $0[.asyncDisposableStackPrototype]
    }
    return .object(runtime.makeAsyncDisposableStack(prototype: prototype))
  }

  /// A pending AsyncDisposableStack with a new, empty DisposeCapability.
  private mutating func makeAsyncDisposableStack(prototype: JSObject) -> JSObject {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    let capability = makeDisposeCapability()
    _ = heap.root(.object(capability))
    return makeObject(
      prototype: prototype, slots: .asyncDisposableStack, values: [.false, .object(capability)])
  }

  /// RequireInternalSlot(asyncDisposableStack, [[AsyncDisposableState]]):
  /// the stack, or nil.
  private func asAsyncDisposableStack(_ value: JSValue) -> JSObject? {
    guard let stack = value.object,
      heap.internalSlots(of: stack)?.kind == InternalSlotKind.asyncDisposableStack.rawValue
    else { return nil }
    return stack
  }

  /// RequireInternalSlot(asyncDisposableStack, [[AsyncDisposableState]]),
  /// throwing a TypeError for anything else.
  private mutating func thisAsyncDisposableStack(_ call: HostCall, _ method: String)
    throws(JSThrow) -> JSObject
  {
    guard let stack = asAsyncDisposableStack(call.this) else {
      throw makeError(
        .typeError, "AsyncDisposableStack.prototype.\(method) called on an incompatible receiver")
    }
    return stack
  }

  /// Whether an AsyncDisposableStack's [[AsyncDisposableState]] is disposed.
  private func isAsyncDisposed(_ stack: JSObject) -> Bool {
    heap.internalSlots(of: stack)?.values[0].boolean == true
  }

  /// An AsyncDisposableStack's [[DisposeCapability]].
  private func asyncDisposeCapability(of stack: JSObject) -> JSObject {
    guard let capability = heap.internalSlots(of: stack)?.values[1].object else {
      preconditionFailure("an AsyncDisposableStack always has a DisposeCapability")
    }
    return capability
  }

  /// The stack and its capability, or a ReferenceError once it is disposed.
  private mutating func pendingAsyncDisposableStack(_ call: HostCall, _ method: String)
    throws(JSThrow) -> (stack: JSObject, capability: JSObject)
  {
    let stack = try thisAsyncDisposableStack(call, method)
    if isAsyncDisposed(stack) {
      throw makeError(
        .referenceError, "AsyncDisposableStack.prototype.\(method): already disposed")
    }
    return (stack, asyncDisposeCapability(of: stack))
  }

  /// AsyncDisposableStack.prototype.adopt ( value, onDisposeAsync ).
  static func asyncDisposableStackAdopt(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (_, capability) = try runtime.pendingAsyncDisposableStack(call, "adopt")
    let value = runtime.argument(call, 0)
    let onDisposeAsync = try runtime.callableArgument(
      call, 1, "AsyncDisposableStack.prototype.adopt")
    let closure = runtime.makeAdoptClosure(value: value, onDispose: onDisposeAsync)
    runtime.appendDisposableResource(
      capability, value: .undefined, method: .object(closure), isAsync: true)
    return value
  }

  /// AsyncDisposableStack.prototype.defer ( onDisposeAsync ).
  static func asyncDisposableStackDefer(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (_, capability) = try runtime.pendingAsyncDisposableStack(call, "defer")
    let onDisposeAsync = try runtime.callableArgument(
      call, 0, "AsyncDisposableStack.prototype.defer")
    runtime.appendDisposableResource(
      capability, value: .undefined, method: onDisposeAsync, isAsync: true)
    return .undefined
  }

  /// AsyncDisposableStack.prototype.disposeAsync ( ), which is also
  /// @@asyncDispose: a promise settled once every resource is disposed.
  static func asyncDisposableStackDisposeAsync(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let constructor = JSValue.object(runtime.currentRealm[.promiseConstructor])
    let promise = try runtime.newPromiseCapability(constructor)
    for value in promise.values { _ = runtime.heap.root(value) }
    guard let stack = runtime.asAsyncDisposableStack(call.this) else {
      let message =
        "AsyncDisposableStack.prototype.disposeAsync called on an incompatible receiver"
      let error = runtime.makeError(.typeError, message)
      _ = try runtime.callFunction(promise.reject, this: .undefined, arguments: [error.value])
      return promise.promise
    }
    if runtime.isAsyncDisposed(stack) {
      _ = try runtime.callFunction(promise.resolve, this: .undefined, arguments: [.undefined])
      return promise.promise
    }
    runtime.heap.withInternalSlots(of: stack) { $0.values[0] = .true }
    try runtime.disposeResourcesAsync(runtime.asyncDisposeCapability(of: stack), settling: promise)
    return promise.promise
  }

  /// get AsyncDisposableStack.prototype.disposed.
  static func asyncDisposableStackDisposed(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    .boolean(runtime.isAsyncDisposed(try runtime.thisAsyncDisposableStack(call, "disposed")))
  }

  /// AsyncDisposableStack.prototype.move ( ): a new stack takes the
  /// resources, and this one is disposed without disposing them.
  static func asyncDisposableStackMove(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (stack, capability) = try runtime.pendingAsyncDisposableStack(call, "move")
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let newStack = runtime.makeAsyncDisposableStack(
      prototype: runtime.currentRealm[.asyncDisposableStackPrototype])
    _ = runtime.heap.root(.object(newStack))
    let emptyCapability = runtime.makeDisposeCapability()
    runtime.heap.withInternalSlots(of: newStack) { $0.values[1] = .object(capability) }
    runtime.heap.withInternalSlots(of: stack) { $0.values = [.true, .object(emptyCapability)] }
    return .object(newStack)
  }

  /// AsyncDisposableStack.prototype.use ( value ).
  static func asyncDisposableStackUse(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (_, capability) = try runtime.pendingAsyncDisposableStack(call, "use")
    let value = runtime.argument(call, 0)
    try runtime.addAsyncDisposableResource(capability, value)
    return value
  }
}
