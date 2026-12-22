import JSBytecode
import JSHeap

/// A Module's environment: made when the module is added, filled when it
/// is linked, with its import bindings as cells pointing at the exporting
/// module's bindings.
extension JSRuntime {
  /// InitializeEnvironment: checks that every re-export resolves, points
  /// each import binding at what it resolves to, makes the `var` bindings
  /// undefined, and makes the top-level functions.
  ///
  /// ECMA-262 section 16.2.1.6.4: <https://tc39.es/ecma262/#sec-source-text-module-record-initialize-environment>
  mutating func initializeEnvironment(_ module: Int) throws(JSThrow) {
    let declarations = modules[module].declarations
    for export in declarations.indirectExports {
      guard case .resolved = resolveExport(module, export.exportName) else {
        throw unresolvableError(export.exportName, module)
      }
    }
    let environment = modules[module].environment
    for entry in declarations.importEntries {
      let imported = modules[module].requested[entry.request]
      let cell: JSObject
      if let importName = entry.importName {
        guard case .resolved(let binding) = resolveExport(imported, importName) else {
          throw unresolvableError(importName, imported)
        }
        cell = importCell(for: binding)
      } else {
        let isDeferred = declarations.requestedModules[entry.request].isDeferred
        cell = namespaceCell(imported, isDeferred: isDeferred)
      }
      heap.setEnvironmentSlot(Int(entry.slot), of: environment, to: .object(cell))
    }
    for slot in declarations.variableSlots {
      heap.setEnvironmentSlot(Int(slot), of: environment, to: .undefined)
    }
    let codeID = modules[module].codeID
    for function in declarations.functions {
      let functionCodeID = codes[codeID].functions[Int(function.function.index)]
      let closure = makeFunctionObject(
        functionCodeID, functionSlots(functionCodeID, environment: .object(environment)))
      heap.setEnvironmentSlot(Int(function.slot), of: environment, to: .object(closure))
    }
  }

  private mutating func unresolvableError(_ name: String, _ module: Int) -> JSThrow {
    makeError(
      .syntaxError,
      "The module '\(modules[module].key)' has no single export named '\(name)'")
  }

  /// The cell an import binding holds for a resolved binding.
  mutating func importCell(for binding: ResolvedBinding) -> JSObject {
    switch binding {
    case .slot(let module, let slot):
      makeImportCell(environment: modules[module].environment, slot: Int(slot))
    case .namespace(let module, let isDeferred): namespaceCell(module, isDeferred: isDeferred)
    }
  }

  /// A cell for a module's namespace object: it points at a one-slot
  /// environment holding the namespace.
  mutating func namespaceCell(_ module: Int, isDeferred: Bool = false) -> JSObject {
    let namespace = moduleNamespace(module, isDeferred: isDeferred)
    let holder = heap.makeEnvironment(parent: nil, slotCount: 1, initialValue: .object(namespace))
    return makeImportCell(environment: holder, slot: 0)
  }

  /// A cell for an import binding: the exporting module's environment and
  /// the slot of the binding there. It is an environment whose parent is
  /// that environment and whose one slot holds the slot number, so that the
  /// binding stays live.
  mutating func makeImportCell(environment: JSObject, slot: Int) -> JSObject {
    heap.makeEnvironment(parent: environment, slotCount: 1, initialValue: .number(Double(slot)))
  }

  /// The value of the binding a cell points at, or empty while it is
  /// uninitialized.
  func importedValue(_ cell: JSObject) -> JSValue {
    guard let environment = heap.parent(ofEnvironment: cell),
      let slot = heap.environmentSlot(0, of: cell).number
    else { return .empty }
    return heap.environmentSlot(Int(slot), of: environment)
  }

  /// The `getImport` instruction: GetBindingValue of an import binding,
  /// through its cell, which throws a ReferenceError while the binding it
  /// names is uninitialized.
  mutating func getImport(_ register: Register, _ name: NameIndex, _ state: ExecutionState)
    throws(JSThrow)
  {
    if let cell = value(register, state).object {
      let bound = importedValue(cell)
      if !bound.isEmpty {
        set(register, state, bound)
        return
      }
    }
    throw makeError(
      .referenceError, "Cannot access '\(nameText(name, state))' before initialization")
  }
}
