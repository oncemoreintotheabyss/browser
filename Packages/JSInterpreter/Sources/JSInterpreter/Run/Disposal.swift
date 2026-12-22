import JSBytecode
import JSHeap

/// The instructions of `using` declarations: a statement list's
/// DisposeCapability, adding each declared value to it, and disposing its
/// resources on the way out.
extension JSRuntime {
  mutating func executeDisposal(_ instruction: Instruction, _ state: inout ExecutionState)
    throws(JSThrow)
  {
    switch instruction {
    case .newDisposeCapability(let destination):
      set(destination, state, .object(makeDisposeCapability()))
    case .addDisposableResource(let capability, let resource):
      try addDisposableResource(disposeCapability(capability, state), value(resource, state))
    case .disposeResources(let capability):
      try disposeResources(disposeCapability(capability, state), completion: nil)
    case .disposeResourcesAfterThrow(let capability, let thrown):
      let completion = JSThrow(value(thrown, state))
      try disposeResources(disposeCapability(capability, state), completion: completion)
      throw completion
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
}
