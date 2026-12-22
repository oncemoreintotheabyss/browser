import JSParser

/// A Module's import and export declarations: the tables of its Source
/// Text Module Record (ParseModule), the functions InitializeEnvironment
/// makes, and what each declaration does when the body reaches it.
///
/// ECMA-262 section 16.2.1.7.1: <https://tc39.es/ecma262/#sec-parsemodule>
extension FunctionCompiler {
  /// The module's requests, entries, and environment, compiling its
  /// top-level functions as it goes.
  mutating func moduleDeclarations(of body: JSNodeList) throws(JSCompileError)
    -> ModuleDeclarations
  {
    var module = ModuleDeclarations()
    module.slotCount = unit.slotCount(of: analysis.rootScope)
    for binding in analysis[analysis.rootScope].bindings where analysis[binding].kind == .var {
      if case .slot(let slot) = unit.placement(of: binding) { module.variableSlots.append(slot) }
    }
    for item in tree[body] {
      try declareImports(of: item, in: &module)
    }
    for item in tree[body] {
      try declareExports(of: item, in: &module)
      try declareFunction(item, in: &module)
    }
    return module
  }

  /// What a module item does when the body reaches it. Imports and
  /// re-exports did their work when the module was linked; a function was
  /// made with the environment.
  mutating func compileModuleItem(_ node: JSNodeID) throws(JSCompileError) {
    switch tree[node].kind {
    case .exportDeclaration(let declaration): try compileStatement(declaration)
    case .exportDefaultDeclaration(let declaration): try compileDefaultExport(declaration)
    default: break
    }
  }

  /// `export default`: a named function or class is an ordinary
  /// declaration; anything else initializes `*default*`, an anonymous
  /// function or class named "default".
  private mutating func compileDefaultExport(_ declaration: JSNodeID) throws(JSCompileError) {
    switch tree[declaration].kind {
    case .functionDeclaration: return
    case .classDeclaration(let parts) where parts.name != nil:
      try compileStatement(declaration)
      return
    default: break
    }
    guard let slot = unit.defaultExportSlot else {
      throw error("A default export without a slot", at: declaration)
    }
    let mark = nextRegister
    let value = allocate()
    if case .classDeclaration(let parts) = tree[declaration].kind {
      try compileClass(declaration, parts, name: Self.defaultName, into: value)
    } else {
      try compileNamed(declaration, name: Self.defaultName, into: value)
    }
    usesClosureEnvironment = true
    emit(.setSlot(closureEnvironment, 0, slot, value))
    release(to: mark)
  }

  static let defaultName = Array("default".utf16)

  /// `new.target`, `import.meta`, `import(...)`, or `import.source(...)`.
  mutating func compileMetaOrImport(_ node: JSNodeID, into destination: Register)
    throws(JSCompileError)
  {
    switch tree[node].kind {
    case .importExpression(let source, _, .source):
      try compileImportSourceCall(source, into: destination)
    case .importExpression(let source, let options, .evaluation):
      try compileImportCall(source, options, isDeferred: false, into: destination)
    case .importExpression(let source, let options, .defer):
      try compileImportCall(source, options, isDeferred: true, into: destination)
    case .metaProperty(.newTarget): emit(.loadNewTarget(destination))
    default: emit(.loadImportMeta(destination))
    }
  }

  /// `import(specifier, options)` or `import.defer(specifier, options)`:
  /// both evaluated in order, then EvaluateImportCall's own steps in one
  /// instruction.
  ///
  /// ECMA-262 section 13.3.10.1: <https://tc39.es/ecma262/#sec-evaluate-import-call>
  private mutating func compileImportCall(
    _ source: JSNodeID,
    _ options: JSNodeID?,
    isDeferred: Bool,
    into destination: Register
  ) throws(JSCompileError) {
    let mark = nextRegister
    let specifier = allocate()
    try compileExpression(source, into: specifier)
    let optionsValue = allocate()
    if let options {
      try compileExpression(options, into: optionsValue)
    } else {
      emit(.loadUndefined(optionsValue))
    }
    emit(
      isDeferred
        ? .importDeferCall(destination, specifier, optionsValue)
        : .importCall(destination, specifier, optionsValue))
    release(to: mark)
  }

  /// `import.source(specifier)`: the specifier evaluated, then
  /// EvaluateImportCall's own steps with phase source in one instruction.
  ///
  /// Source phase imports: <https://tc39.es/proposal-source-phase-imports/#sec-import-call-runtime-semantics-evaluation>
  private mutating func compileImportSourceCall(_ source: JSNodeID, into destination: Register)
    throws(JSCompileError)
  {
    let mark = nextRegister
    let specifier = allocate()
    try compileExpression(source, into: specifier)
    emit(.importSourceCall(destination, specifier))
    release(to: mark)
  }

  // MARK: Imports

  private mutating func declareImports(of item: JSNodeID, in module: inout ModuleDeclarations)
    throws(JSCompileError)
  {
    switch tree[item].kind {
    case .importDeclaration(let specifiers, let source, let attributes, let phase):
      let request = try requestIndex(
        source, attributes, isDeferred: phase == .defer, in: &module)
      for specifier in tree[specifiers] {
        let (local, importName) = try importedName(specifier)
        let slot = try moduleSlot(declaredBy: local)
        module.importEntries.append(
          ModuleImportEntry(request: request, importName: importName, slot: slot))
      }
    case .exportNamedDeclaration(_, let source?, let attributes),
      .exportAllDeclaration(_, let source, let attributes):
      _ = try requestIndex(source, attributes, in: &module)
    default: break
    }
  }

  /// The local name node of an import specifier and the name it imports,
  /// nil for the namespace.
  private func importedName(_ specifier: JSNodeID) throws(JSCompileError) -> (JSNodeID, String?) {
    switch tree[specifier].kind {
    case .importDefaultSpecifier(let local): (local, "default")
    case .importNamespaceSpecifier(let local): (local, nil)
    case .importSpecifier(let imported, let local): (local, moduleName(of: imported))
    default: throw error("Not an import specifier", at: specifier)
    }
  }

  /// The index of a ModuleRequest, added the first time it is seen.
  private func requestIndex(
    _ source: JSNodeID,
    _ attributes: JSNodeList,
    isDeferred: Bool = false,
    in module: inout ModuleDeclarations
  ) throws(JSCompileError) -> Int {
    var request = ModuleRequest(specifier: moduleName(of: source), isDeferred: isDeferred)
    for attribute in tree[attributes] {
      guard case .importAttribute(let key, let value) = tree[attribute].kind else { continue }
      request.attributes.append(
        ModuleImportAttribute(key: moduleName(of: key), value: moduleName(of: value)))
    }
    if let index = module.requestedModules.firstIndex(where: { Self.isSame($0, request) }) {
      return index
    }
    module.requestedModules.append(request)
    return module.requestedModules.count - 1
  }

  /// ModuleRequestsEqual: the same specifier and the same attributes, in
  /// any order, in the same phase.
  private static func isSame(_ left: ModuleRequest, _ right: ModuleRequest) -> Bool {
    left.specifier == right.specifier && left.isDeferred == right.isDeferred
      && left.attributes.count == right.attributes.count
      && left.attributes.allSatisfy { right.attributes.contains($0) }
  }

  // MARK: Exports

  private mutating func declareExports(of item: JSNodeID, in module: inout ModuleDeclarations)
    throws(JSCompileError)
  {
    switch tree[item].kind {
    case .exportDeclaration(let declaration):
      for nameNode in declaredNames(of: declaration) {
        let slot = try moduleSlot(declaredBy: nameNode)
        module.localExports.append(
          ModuleLocalExport(exportName: moduleName(of: nameNode), slot: slot))
      }
    case .exportDefaultDeclaration(let declaration):
      let slot = try defaultExportSlot(of: declaration)
      module.localExports.append(ModuleLocalExport(exportName: "default", slot: slot))
    case .exportNamedDeclaration(let specifiers, let source, let attributes):
      var request: Int?
      if let source { request = try requestIndex(source, attributes, in: &module) }
      for specifier in tree[specifiers] {
        try declareExport(specifier, from: request, in: &module)
      }
    case .exportAllDeclaration(let exported, let source, let attributes):
      let request = try requestIndex(source, attributes, in: &module)
      if let exported {
        module.indirectExports.append(
          ModuleIndirectExport(
            exportName: moduleName(of: exported), request: request, importName: nil))
      } else {
        module.starExports.append(request)
      }
    default: break
    }
  }

  /// One `local as exported` of `export { ... }`: a re-export when it has a
  /// `from`, or when its local name is an import (of the namespace too, as
  /// `export * as` would be).
  private func declareExport(
    _ specifier: JSNodeID,
    from request: Int?,
    in module: inout ModuleDeclarations
  ) throws(JSCompileError) {
    guard case .exportSpecifier(let local, let exported) = tree[specifier].kind else { return }
    let exportName = moduleName(of: exported)
    if let request {
      module.indirectExports.append(
        ModuleIndirectExport(
          exportName: exportName, request: request, importName: moduleName(of: local)))
      return
    }
    guard let binding = analysis.reference(at: local)?.binding,
      case .slot(let slot) = unit.placement(of: binding)
    else { throw error("An export of a name the module does not declare", at: local) }
    if let entry = module.importEntries.first(where: { $0.slot == slot }) {
      module.indirectExports.append(
        ModuleIndirectExport(
          exportName: exportName, request: entry.request, importName: entry.importName))
      return
    }
    module.localExports.append(ModuleLocalExport(exportName: exportName, slot: slot))
  }

  /// The slot a default export's value lives in: its name's, or
  /// `*default*`.
  private func defaultExportSlot(of declaration: JSNodeID) throws(JSCompileError) -> UInt16 {
    switch tree[declaration].kind {
    case .functionDeclaration(let function):
      if let name = function.name { return try moduleSlot(declaredBy: name) }
    case .classDeclaration(let parts):
      if let name = parts.name { return try moduleSlot(declaredBy: name) }
    default: break
    }
    guard let slot = unit.defaultExportSlot else {
      throw error("A default export without a slot", at: declaration)
    }
    return slot
  }

  /// The names an exported declaration binds (BoundNames).
  private func declaredNames(of declaration: JSNodeID) -> [JSNodeID] {
    switch tree[declaration].kind {
    case .variableDeclaration(_, let declarators):
      return tree[declarators].flatMap { declarator -> [JSNodeID] in
        guard case .variableDeclarator(let target, _) = tree[declarator].kind else { return [] }
        return PatternNames.identifiers(in: target, tree: tree)
      }
    case .functionDeclaration(let function): return function.name.map { [$0] } ?? []
    case .classDeclaration(let parts): return parts.name.map { [$0] } ?? []
    default: return []
    }
  }

  // MARK: Functions

  /// A function declared at the top level, plainly or exported: compiled
  /// now and made by InitializeEnvironment, so that it exists before the
  /// body runs, even for a module that imports it in a cycle.
  private mutating func declareFunction(_ item: JSNodeID, in module: inout ModuleDeclarations)
    throws(JSCompileError)
  {
    var declaration = item
    var isDefault = false
    switch tree[item].kind {
    case .exportDeclaration(let inner): declaration = inner
    case .exportDefaultDeclaration(let inner):
      declaration = inner
      isDefault = true
    default: break
    }
    guard case .functionDeclaration(let function) = tree[declaration].kind else { return }
    let slot = try isDefault ? defaultExportSlot(of: declaration) : functionSlot(function, item)
    let index = try compileFunctionCode(
      declaration, function, name: isDefault ? Self.defaultName : nil, kind: .normal)
    module.functions.append(ModuleFunction(function: index, slot: slot))
  }

  private func functionSlot(_ function: JSFunction, _ item: JSNodeID) throws(JSCompileError)
    -> UInt16
  {
    guard let name = function.name else { throw error("A function without a name", at: item) }
    return try moduleSlot(declaredBy: name)
  }

  // MARK: Names and slots

  /// The module environment slot of the binding an identifier declares.
  private func moduleSlot(declaredBy node: JSNodeID) throws(JSCompileError) -> UInt16 {
    guard let binding = analysis.binding(declaredBy: node),
      case .slot(let slot) = unit.placement(of: binding)
    else { throw error("A module binding without a slot", at: node) }
    return slot
  }

  /// The text of an identifier or a string literal: a specifier, an
  /// import or export name, or an attribute.
  func moduleName(of node: JSNodeID) -> String {
    switch tree[node].kind {
    case .identifier(let nameID): tree.name(nameID)
    case .stringLiteral(let stringID): String(decoding: tree.string(stringID), as: UTF16.self)
    default: ""
    }
  }
}
