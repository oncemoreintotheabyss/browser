import JSBytecode
import JSHeap

/// The instructions of `using` and `await using` declarations: a statement
/// list's DisposeCapability, adding each declared value to it, and
/// disposing its resources on the way out.
extension JSRuntime {
  mutating func executeDisposal(_ instruction: Instruction, _ state: inout ExecutionState)
    throws(JSThrow)
  {
    switch instruction {
    case .newDisposeCapability(let destination):
      set(destination, state, .object(makeDisposeCapability()))
    case .addDisposableResource(let capability, let resource):
      try addDisposableResource(disposeCapability(capability, state), value(resource, state))
    case .addAsyncDisposableResource(let capability, let resource):
      try addAsyncDisposableResource(disposeCapability(capability, state), value(resource, state))
    case .disposeResources(let capability):
      try disposeResources(disposeCapability(capability, state), completion: nil)
    case .disposeResourcesAfterThrow(let capability, let thrown):
      let completion = JSThrow(value(thrown, state))
      try disposeResources(disposeCapability(capability, state), completion: completion)
      throw completion
    case .disposeResourcesAsync(let destination, let capability):
      let promise = try disposeResourcesAsync(disposeCapability(capability, state), completion: nil)
      set(destination, state, promise ?? .undefined)
    case .disposeResourcesAsyncAfterThrow(let destination, let capability, let thrown):
      let completion = JSThrow(value(thrown, state))
      let promise = try disposeResourcesAsync(
        disposeCapability(capability, state), completion: completion)
      guard let promise else { throw completion }
      set(destination, state, promise)
    default: preconditionFailure("Unhandled instruction \(instruction)")
    }
  }

  /// The capability `newDisposeCapability` put in the register.
  private func disposeCapability(_ register: Register, _ state: ExecutionState) -> JSObject {
    guard let capability = value(register, state).object else {
      preconditionFailure("A dispose instruction's register holds no DisposeCapability")
    }
    return capability
  }

  /// DisposeResources for an `await using` statement list: a promise that
  /// settles once every resource is disposed, or nil if the capability
  /// holds none, so nothing is awaited.
  private mutating func disposeResourcesAsync(_ capability: JSObject, completion: JSThrow?)
    throws(JSThrow) -> JSValue?
  {
    if heap.internalSlots(of: capability)?.values.isEmpty ?? true { return nil }
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    let constructor = JSValue.object(currentRealm[.promiseConstructor])
    let promise = try newPromiseCapability(constructor)
    for value in promise.values { _ = heap.root(value) }
    try disposeResourcesAsync(capability, completion: completion, settling: promise)
    return promise.promise
  }
}
