extension JSScopeAnalyzer {
  /// Visits an import or export declaration. Returns false if `nodeID` is neither.
  ///
  /// An import binds its local names in the module scope. `export { a }` without `from` refers to
  /// the module's binding `a`, so its local name is a reference.
  mutating func visitModuleItem(_ nodeID: JSNodeID) -> Bool {
    switch tree[nodeID].kind {
    case .exportAllDeclaration: break
    case .exportDeclaration(let declaration): visit(declaration)
    case .exportDefaultDeclaration(let declaration): visit(declaration)
    case .exportNamedDeclaration(let specifiers, let source, _):
      guard source == nil else { break }
      for specifier in tree[specifiers] {
        guard case .exportSpecifier(let local, _) = tree[specifier].kind else { continue }
        reference(local, access: .read)
      }
    case .importDeclaration(let specifiers, _, _, _):
      for specifier in tree[specifiers] {
        declareImport(specifier)
      }
    default: return false
    }
    return true
  }

  private mutating func declareImport(_ specifier: JSNodeID) {
    switch tree[specifier].kind {
    case .importDefaultSpecifier(let local), .importNamespaceSpecifier(let local),
      .importSpecifier(_, let local):
      declare(local, as: .import, in: currentScope)
    default:
      break
    }
  }
}
