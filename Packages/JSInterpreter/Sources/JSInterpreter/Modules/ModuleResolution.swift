import JSBytecode

/// A ResolvedBinding Record: the module and the binding an export name
/// leads to, through any re-exports.
enum ResolvedBinding: Equatable {
  /// A binding in a slot of the module's environment.
  case slot(module: Int, slot: UInt16)
  /// The module's namespace object (`export * as ns from`), or its deferred
  /// one (`import defer * as ns` exported again).
  case namespace(module: Int, isDeferred: Bool)

  var module: Int {
    switch self {
    case .slot(let module, _), .namespace(let module, _): module
    }
  }
}

/// What ResolveExport finds: one binding, none (null), or several (ambiguous).
enum ExportResolution: Equatable {
  case resolved(ResolvedBinding)
  case notFound
  case ambiguous
}

/// Resolving export names through re-exports, for linking and for
/// namespace objects.
extension JSRuntime {
  /// ResolveExport ( exportName [ , resolveSet ] ).
  ///
  /// ECMA-262 section 16.2.1.7.2.2: <https://tc39.es/ecma262/#sec-resolveexport>
  func resolveExport(_ module: Int, _ exportName: String) -> ExportResolution {
    var resolveSet: [(Int, String)] = []
    return resolveExport(module, exportName, &resolveSet)
  }

  private func resolveExport(
    _ module: Int,
    _ exportName: String,
    _ resolveSet: inout [(Int, String)]
  ) -> ExportResolution {
    if resolveSet.contains(where: { $0.0 == module && $0.1 == exportName }) { return .notFound }
    resolveSet.append((module, exportName))
    let declarations = modules[module].declarations
    if let local = declarations.localExports.first(where: { $0.exportName == exportName }) {
      return .resolved(.slot(module: module, slot: local.slot))
    }
    if let indirect = declarations.indirectExports.first(where: { $0.exportName == exportName }) {
      let imported = modules[module].requested[indirect.request]
      guard let importName = indirect.importName else {
        let isDeferred = declarations.requestedModules[indirect.request].isDeferred
        return .resolved(.namespace(module: imported, isDeferred: isDeferred))
      }
      return resolveExport(imported, importName, &resolveSet)
    }
    if exportName == "default" { return .notFound }
    return resolveStarExport(module, exportName, &resolveSet)
  }

  /// ResolveExport's search of `export * from`: the one binding every star
  /// export that has the name agrees on.
  private func resolveStarExport(
    _ module: Int,
    _ exportName: String,
    _ resolveSet: inout [(Int, String)]
  ) -> ExportResolution {
    var starResolution: ResolvedBinding?
    for request in modules[module].declarations.starExports {
      let imported = modules[module].requested[request]
      switch resolveExport(imported, exportName, &resolveSet) {
      case .ambiguous: return .ambiguous
      case .notFound: continue
      case .resolved(let resolution):
        if let starResolution, starResolution != resolution { return .ambiguous }
        starResolution = resolution
      }
    }
    return starResolution.map { .resolved($0) } ?? .notFound
  }

  /// GetExportedNames ( [ exportStarSet ] ).
  ///
  /// ECMA-262 section 16.2.1.7.2.1: <https://tc39.es/ecma262/#sec-getexportednames>
  func exportedNames(_ module: Int) -> [String] {
    var exportStarSet: Set<Int> = []
    return exportedNames(module, &exportStarSet)
  }

  private func exportedNames(_ module: Int, _ exportStarSet: inout Set<Int>) -> [String] {
    guard exportStarSet.insert(module).inserted else { return [] }
    let declarations = modules[module].declarations
    var names =
      declarations.localExports.map(\.exportName) + declarations.indirectExports.map(\.exportName)
    for request in declarations.starExports {
      let imported = modules[module].requested[request]
      for name in exportedNames(imported, &exportStarSet)
      where name != "default" && !names.contains(name) {
        names.append(name)
      }
    }
    return names
  }
}
