import JSHeap

/// DisposableStack objects (ECMA-262 section 27.3).
extension JSRuntime {
  mutating func installDisposableStackBuiltins(_ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.disposableStackPrototype] = prototype
    defineConstructor(
      "DisposableStack", 0, prototype: prototype, context, Self.disposableStackConstructor)
    defineMethod(prototype, "adopt", 2, context, Self.disposableStackAdopt)
    defineMethod(prototype, "defer", 1, context, Self.disposableStackDefer)
    let dispose = defineMethod(prototype, "dispose", 0, context, Self.disposableStackDispose)
    defineGetter(
      prototype, key: heap.propertyKey("disposed"), name: "disposed", context,
      Self.disposableStackDisposed)
    defineMethod(prototype, "move", 0, context, Self.disposableStackMove)
    defineMethod(prototype, "use", 1, context, Self.disposableStackUse)
    defineBuiltinProperty(prototype, .symbol(symbols.dispose), .object(dispose))
    defineToStringTag(prototype, "DisposableStack")
  }

  /// DisposableStack ( ).
  ///
  /// ECMA-262 section 27.3.1.1: <https://tc39.es/ecma262/#sec-disposablestack>
  static func disposableStackConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor DisposableStack requires 'new'")
    }
    let prototype = try runtime.prototype(from: call.newTarget) { $0[.disposableStackPrototype] }
    return .object(runtime.makeDisposableStack(prototype: prototype))
  }

  /// A pending DisposableStack with a new, empty DisposeCapability.
  private mutating func makeDisposableStack(prototype: JSObject) -> JSObject {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    let capability = makeDisposeCapability()
    _ = heap.root(.object(capability))
    return makeObject(
      prototype: prototype, slots: .disposableStack, values: [.false, .object(capability)])
  }

  /// RequireInternalSlot(disposableStack, [[DisposableState]]): the stack.
  private mutating func thisDisposableStack(_ call: HostCall, _ method: String)
    throws(JSThrow) -> JSObject
  {
    guard let stack = call.this.object,
      heap.internalSlots(of: stack)?.kind == InternalSlotKind.disposableStack.rawValue
    else {
      throw makeError(
        .typeError, "DisposableStack.prototype.\(method) called on an incompatible receiver")
    }
    return stack
  }

  /// Whether a DisposableStack's [[DisposableState]] is disposed.
  private func isDisposed(_ stack: JSObject) -> Bool {
    heap.internalSlots(of: stack)?.values[0].boolean == true
  }

  /// A DisposableStack's [[DisposeCapability]].
  private func disposeCapability(of stack: JSObject) -> JSObject {
    guard let capability = heap.internalSlots(of: stack)?.values[1].object else {
      preconditionFailure("a DisposableStack always has a DisposeCapability")
    }
    return capability
  }

  /// The stack and its capability, or a ReferenceError once it is disposed.
  private mutating func pendingDisposableStack(_ call: HostCall, _ method: String)
    throws(JSThrow) -> (stack: JSObject, capability: JSObject)
  {
    let stack = try thisDisposableStack(call, method)
    if isDisposed(stack) {
      throw makeError(.referenceError, "DisposableStack.prototype.\(method): already disposed")
    }
    return (stack, disposeCapability(of: stack))
  }

  /// DisposableStack.prototype.adopt ( value, onDispose ).
  static func disposableStackAdopt(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (_, capability) = try runtime.pendingDisposableStack(call, "adopt")
    let value = runtime.argument(call, 0)
    let onDispose = try runtime.callableArgument(call, 1, "DisposableStack.prototype.adopt")
    let closure = runtime.makeAdoptClosure(value: value, onDispose: onDispose)
    runtime.appendDisposableResource(capability, value: .undefined, method: .object(closure))
    return value
  }

  /// The closure `adopt` adds to the stack: it calls onDispose with the
  /// value.
  mutating func makeAdoptClosure(value: JSValue, onDispose: JSValue) -> JSObject {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    let record = heap.makeObject(prototype: nil)
    let slots = InternalSlots(
      kind: InternalSlotKind.disposableStackAdopt.rawValue, values: [value, onDispose])
    heap.setInternalSlots(slots, of: record)
    _ = heap.root(.object(record))
    return makeClosure(.disposableStackAdoptCallback, length: 0, data: .object(record))
  }

  /// The closure `adopt` makes, which AsyncDisposableStack's `adopt` makes
  /// too: calls onDispose with the value and returns what it returns.
  static func disposableStackAdoptCallback(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    guard let record = call.data.object, let values = runtime.heap.internalSlots(of: record)?.values
    else { return .undefined }
    return try runtime.callFunction(values[1], this: .undefined, arguments: [values[0]])
  }

  /// DisposableStack.prototype.defer ( onDispose ).
  static func disposableStackDefer(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (_, capability) = try runtime.pendingDisposableStack(call, "defer")
    let onDispose = try runtime.callableArgument(call, 0, "DisposableStack.prototype.defer")
    runtime.appendDisposableResource(capability, value: .undefined, method: onDispose)
    return .undefined
  }

  /// DisposableStack.prototype.dispose ( ), which is also @@dispose.
  static func disposableStackDispose(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let stack = try runtime.thisDisposableStack(call, "dispose")
    if runtime.isDisposed(stack) { return .undefined }
    runtime.heap.withInternalSlots(of: stack) { $0.values[0] = .true }
    try runtime.disposeResources(runtime.disposeCapability(of: stack), completion: nil)
    return .undefined
  }

  /// get DisposableStack.prototype.disposed.
  static func disposableStackDisposed(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    .boolean(runtime.isDisposed(try runtime.thisDisposableStack(call, "disposed")))
  }

  /// DisposableStack.prototype.move ( ): a new stack takes the resources,
  /// and this one is disposed without disposing them.
  static func disposableStackMove(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (stack, capability) = try runtime.pendingDisposableStack(call, "move")
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let newStack = runtime.makeDisposableStack(
      prototype: runtime.currentRealm[.disposableStackPrototype])
    _ = runtime.heap.root(.object(newStack))
    let emptyCapability = runtime.makeDisposeCapability()
    runtime.heap.withInternalSlots(of: newStack) { $0.values[1] = .object(capability) }
    runtime.heap.withInternalSlots(of: stack) { $0.values = [.true, .object(emptyCapability)] }
    return .object(newStack)
  }

  /// DisposableStack.prototype.use ( value ).
  static func disposableStackUse(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (_, capability) = try runtime.pendingDisposableStack(call, "use")
    let value = runtime.argument(call, 0)
    try runtime.addDisposableResource(capability, value)
    return value
  }
}
