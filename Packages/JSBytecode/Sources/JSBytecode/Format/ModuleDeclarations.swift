/// What a Module's code declares for its Source Text Module Record: the
/// modules it requests, its import and export entries, and what
/// InitializeEnvironment puts in its environment before its body runs.
///
/// A Module's top-level bindings all live in one environment, the module
/// environment, whose slots are numbered here. Its code runs with that
/// environment as its [[Environment]], so the interpreter makes the
/// environment, fills it, and links it before the code starts.
///
/// ECMA-262 section 16.2.1.7: <https://tc39.es/ecma262/#sec-source-text-module-records>
public struct ModuleDeclarations: Hashable, Sendable {
  /// [[RequestedModules]], in source order, each once.
  public var requestedModules: [ModuleRequest] = []
  /// [[ImportEntries]], each with the slot of its local binding.
  public var importEntries: [ModuleImportEntry] = []
  /// [[LocalExportEntries]], each with the slot of its local binding.
  public var localExports: [ModuleLocalExport] = []
  /// [[IndirectExportEntries]]: re-exports of another module's bindings.
  public var indirectExports: [ModuleIndirectExport] = []
  /// [[StarExportEntries]]: `export * from`, as indexes into
  /// `requestedModules`.
  public var starExports: [Int] = []
  /// How many slots the module environment has.
  public var slotCount = 0
  /// The slots of the `var` bindings, which start undefined; every other
  /// slot starts uninitialized.
  public var variableSlots: [UInt16] = []
  /// The functions declared at the top level, made when the environment is
  /// initialized.
  public var functions: [ModuleFunction] = []
  /// [[HasTLA]]: whether the body contains `await` outside any function.
  public var hasTopLevelAwait = false

  public init() {}
}

/// A ModuleRequest Record: a specifier, its import attributes, and its
/// phase.
public struct ModuleRequest: Hashable, Sendable {
  public var specifier: String
  /// The attributes, as key and value, in source order.
  public var attributes: [ModuleImportAttribute]
  /// [[Phase]] is defer: `import defer * as ns`, whose module is not
  /// evaluated with the importing one, only its asynchronous dependencies.
  /// The same module imported both ways is two requests.
  ///
  /// <https://tc39.es/proposal-defer-import-eval/#sec-modulerequest-record>
  public var isDeferred: Bool

  public init(
    specifier: String, attributes: [ModuleImportAttribute] = [], isDeferred: Bool = false
  ) {
    self.specifier = specifier
    self.attributes = attributes
    self.isDeferred = isDeferred
  }
}

/// One `with { key: "value" }` attribute of an import.
public struct ModuleImportAttribute: Hashable, Sendable {
  public var key: String
  public var value: String

  public init(key: String, value: String) {
    self.key = key
    self.value = value
  }
}

/// An ImportEntry Record and the slot of its binding.
public struct ModuleImportEntry: Hashable, Sendable {
  /// An index into `requestedModules`.
  public var request: Int
  /// [[ImportName]]: the name imported, or nil for the namespace object
  /// (`import * as ns`).
  public var importName: String?
  public var slot: UInt16

  public init(request: Int, importName: String?, slot: UInt16) {
    self.request = request
    self.importName = importName
    self.slot = slot
  }
}

/// A local ExportEntry Record: a name exported for a binding of the
/// module's own.
public struct ModuleLocalExport: Hashable, Sendable {
  public var exportName: String
  public var slot: UInt16

  public init(exportName: String, slot: UInt16) {
    self.exportName = exportName
    self.slot = slot
  }
}

/// An indirect ExportEntry Record: a name exported for another module's
/// export.
public struct ModuleIndirectExport: Hashable, Sendable {
  public var exportName: String
  /// An index into `requestedModules`.
  public var request: Int
  /// The name exported by that module, or nil for its namespace object
  /// (`export * as ns from`).
  public var importName: String?

  public init(exportName: String, request: Int, importName: String?) {
    self.exportName = exportName
    self.request = request
    self.importName = importName
  }
}

/// A function declared at a Module's top level: the nested function to
/// make, closing over the module environment, and the slot it goes in.
public struct ModuleFunction: Hashable, Sendable {
  public var function: FunctionIndex
  public var slot: UInt16

  public init(function: FunctionIndex, slot: UInt16) {
    self.function = function
    self.slot = slot
  }
}
