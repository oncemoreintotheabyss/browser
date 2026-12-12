import JSBytecode
import JSHeap

/// The bindings of a `with` statement's object environment record (ECMA-262
/// section 9.1.1.2), whose binding object is the statement's object and
/// whose [[IsWithEnvironment]] is true.
extension JSRuntime {
  mutating func executeWith(_ instruction: Instruction, _ state: inout ExecutionState)
    throws(JSThrow)
  {
    switch instruction {
    case .resolveWithBinding(let destination, let object, let name):
      let bindingObject = value(object, state)
      if try withHasBinding(bindingObject, key(name, state)) {
        set(destination, state, bindingObject)
      }
    case .getWithBinding(let destination, let object, let name):
      let result = try withBindingValue(value(object, state), key(name, state), state)
      set(destination, state, result)
    case .setWithBinding(let object, let name, let source):
      try setWithBinding(value(object, state), key(name, state), value(source, state), state)
    default: preconditionFailure("Unhandled instruction \(instruction)")
    }
  }

  /// HasBinding ( N ), with @@unscopables.
  ///
  /// ECMA-262 section 9.1.1.2.1: <https://tc39.es/ecma262/#sec-object-environment-records-hasbinding-n>
  private mutating func withHasBinding(_ bindingObject: JSValue, _ key: PropertyKey)
    throws(JSThrow) -> Bool
  {
    guard let object = bindingObject.object, heap.hasProperty(object, key) else { return false }
    let unscopables = try get(object, .symbol(symbols.unscopables), receiver: bindingObject)
    guard let blockList = unscopables.object else { return true }
    return !toBoolean(try get(blockList, key, receiver: unscopables))
  }

  /// GetBindingValue ( N, S ).
  ///
  /// ECMA-262 section 9.1.1.2.6: <https://tc39.es/ecma262/#sec-object-environment-records-getbindingvalue-n-s>
  private mutating func withBindingValue(
    _ bindingObject: JSValue, _ key: PropertyKey, _ state: ExecutionState
  ) throws(JSThrow) -> JSValue {
    guard let object = bindingObject.object else { return .undefined }
    guard heap.hasProperty(object, key) else {
      if !state.isStrict { return .undefined }
      throw makeError(.referenceError, "\(keyDescription(key)) is not defined")
    }
    return try get(object, key, receiver: bindingObject)
  }

  /// SetMutableBinding ( N, V, S ).
  ///
  /// ECMA-262 section 9.1.1.2.5: <https://tc39.es/ecma262/#sec-object-environment-records-setmutablebinding-n-v-s>
  private mutating func setWithBinding(
    _ bindingObject: JSValue, _ key: PropertyKey, _ value: JSValue, _ state: ExecutionState
  ) throws(JSThrow) {
    guard let object = bindingObject.object else { return }
    if !heap.hasProperty(object, key), state.isStrict {
      throw makeError(.referenceError, "\(keyDescription(key)) is not defined")
    }
    try putValue(bindingObject, key, value, isStrict: state.isStrict)
  }
}
