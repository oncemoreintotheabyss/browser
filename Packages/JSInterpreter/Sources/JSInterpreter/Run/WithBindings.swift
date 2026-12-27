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
    case .evalVariables(let destination, let environment, let hops, let slot):
      set(destination, state, evalVariables(value(environment, state), hops: hops, slot: slot))
    case .declareEvalVariable(let object, let name):
      try declareEvalVariable(value(object, state), key(name, state))
    // The global environment's HasBinding, asked as a `with` object's is.
    case .hasGlobalBinding(let destination, let name):
      set(destination, state, .boolean(try hasGlobalBinding(key(name, state), state)))
    default: try executeModuleInstruction(instruction, &state)
    }
  }

  /// The object holding the `var`s and functions sloppy direct eval code
  /// declared in a function's variable environment, made the first time:
  /// its bindings are asked like a `with` object's, and with no prototype
  /// it has only them.
  private mutating func evalVariables(_ environment: JSValue, hops: UInt16, slot: UInt16)
    -> JSValue
  {
    let current = slotValue(environment, hops: hops, slot: slot)
    if current.isObject { return current }
    let object = JSValue.object(heap.makeObject(prototype: nil))
    setSlotValue(environment, hops: hops, slot: slot, object)
    return object
  }

  /// CreateMutableBinding ( N, true ) and InitializeBinding ( N, undefined )
  /// of EvalDeclarationInstantiation, for a name the object does not have.
  ///
  /// ECMA-262 section 19.2.1.3: <https://tc39.es/ecma262/#sec-evaldeclarationinstantiation>
  private mutating func declareEvalVariable(_ variables: JSValue, _ key: PropertyKey)
    throws(JSThrow)
  {
    guard let object = variables.object, try !hasOwnProperty(object, key) else { return }
    _ = try defineOwnProperty(
      object, key, .data(.undefined, writable: true, enumerable: true, configurable: true))
  }

  /// HasBinding ( N ), with @@unscopables.
  ///
  /// ECMA-262 section 9.1.1.2.1: <https://tc39.es/ecma262/#sec-object-environment-records-hasbinding-n>
  private mutating func withHasBinding(_ bindingObject: JSValue, _ key: PropertyKey)
    throws(JSThrow) -> Bool
  {
    guard let object = bindingObject.object, try hasProperty(object, key) else { return false }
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
    guard try hasProperty(object, key) else {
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
    if try !hasProperty(object, key), state.isStrict {
      throw makeError(.referenceError, "\(keyDescription(key)) is not defined")
    }
    try putValue(bindingObject, key, value, isStrict: state.isStrict)
  }
}
