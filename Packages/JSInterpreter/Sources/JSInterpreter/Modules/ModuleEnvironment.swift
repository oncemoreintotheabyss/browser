import JSBytecode
import JSHeap

/// A Module's environment: made and filled before its body runs, with its
/// import bindings as cells pointing at the exporting module's bindings.
extension JSRuntime {
  /// InitializeEnvironment's own part: a new module environment whose `var`
  /// bindings are undefined, whose top-level functions are made, and whose
  /// other bindings, imports included, are uninitialized until linked or
  /// declared.
  ///
  /// ECMA-262 section 16.2.1.6.4: <https://tc39.es/ecma262/#sec-source-text-module-record-initialize-environment>
  mutating func makeModuleEnvironment(_ codeID: Int, _ module: ModuleDeclarations) -> JSObject {
    let environment = heap.makeEnvironment(
      parent: nil, slotCount: module.slotCount, initialValue: .empty)
    for slot in module.variableSlots {
      heap.setEnvironmentSlot(Int(slot), of: environment, to: .undefined)
    }
    for function in module.functions {
      let functionCodeID = codes[codeID].functions[Int(function.function.index)]
      let closure = makeFunctionObject(
        functionCodeID, functionSlots(functionCodeID, environment: .object(environment)))
      heap.setEnvironmentSlot(Int(function.slot), of: environment, to: .object(closure))
    }
    return environment
  }

  /// A cell for an import binding: the exporting module's environment and
  /// the slot of the binding there. It is an environment whose parent is
  /// that environment and whose one slot holds the slot number, so that the
  /// binding stays live.
  mutating func makeImportCell(environment: JSObject, slot: Int) -> JSObject {
    heap.makeEnvironment(parent: environment, slotCount: 1, initialValue: .number(Double(slot)))
  }

  /// The `getImport` instruction: GetBindingValue of an import binding,
  /// through its cell, which throws a ReferenceError while the binding it
  /// names is uninitialized.
  mutating func getImport(_ register: Register, _ name: NameIndex, _ state: ExecutionState)
    throws(JSThrow)
  {
    if let cell = value(register, state).object, let environment = heap.parent(ofEnvironment: cell),
      let slot = heap.environmentSlot(0, of: cell).number
    {
      let bound = heap.environmentSlot(Int(slot), of: environment)
      if !bound.isEmpty {
        set(register, state, bound)
        return
      }
    }
    throw makeError(
      .referenceError, "Cannot access '\(nameText(name, state))' before initialization")
  }
}
