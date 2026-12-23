import JSLexer

/// Export declarations and their early errors.
extension JSParser {
  /// ExportDeclaration. `token` is `export`.
  mutating func parseExportDeclaration() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    switch token.kind {
    case .punctuator(.multiply):
      return try parseExportAll(from: start)
    case .punctuator(.leftBrace):
      return try parseExportNamed(from: start)
    default:
      break
    }
    if try eatKeyword(.default) {
      return try parseExportDefault(from: start)
    }
    let declaration = try parseExportedDeclaration()
    var names: [JSNodeID] = []
    collectDeclaredNames(of: declaration, into: &names)
    for name in names {
      if let nameID = identifierName(of: name) {
        try addExportedName(nameID, at: self.start(of: name))
      }
    }
    return makeNode(.exportDeclaration(declaration: declaration), from: start)
  }

  /// The declaration after `export`: `var`, `let`, `const`, a function, or a class.
  private mutating func parseExportedDeclaration() throws(JSSyntaxError) -> JSNodeID {
    if isPunctuator(.atSign) { return try parseClass(isDeclaration: true) }
    return switch keyword {
    case .var: try parseVariableStatement(kind: .var)
    case .let: try parseVariableStatement(kind: .let)
    case .const: try parseVariableStatement(kind: .const)
    case .class: try parseClass(isDeclaration: true)
    case .function: try parseFunctionDeclaration()
    case .async where isAsyncFunctionStart: try parseFunctionDeclaration(isAsync: true)
    default: throw unexpectedToken()
    }
  }

  /// The `identifier` nodes a declaration statement binds.
  private func collectDeclaredNames(of declaration: JSNodeID, into names: inout [JSNodeID]) {
    switch kind(of: declaration) {
    case .variableDeclaration(_, let declarations):
      for declarator in tree[declarations] {
        if case .variableDeclarator(let target, _) = kind(of: declarator) {
          collectBoundNames(of: target, into: &names)
        }
      }
    case .classDeclaration(let parts):
      if let name = parts.name { names.append(name) }
    case .functionDeclaration(let function):
      if let name = function.name { names.append(name) }
    default:
      break
    }
  }

  private mutating func addExportedName(_ name: JSNameID, at offset: Int) throws(JSSyntaxError) {
    if !module.exportedNames.insert(name).inserted {
      throw syntaxError("Duplicate export name", at: offset)
    }
  }

  /// The name a ModuleExportName node exports or imports under.
  private mutating func exportName(of nodeID: JSNodeID) -> JSNameID? {
    switch kind(of: nodeID) {
    case .identifier(let name): name
    case .stringLiteral(let value): intern(String(decoding: tree.string(value), as: UTF16.self))
    default: nil
    }
  }

  /// `export * from "module"` or `export * as name from "module"`.
  private mutating func parseExportAll(from start: Int) throws(JSSyntaxError) -> JSNodeID {
    try advance()
    var exported: JSNodeID?
    if try eatKeyword(.as) {
      let offset = startOffset
      let name = try parseModuleExportName()
      exported = name
      if let nameID = exportName(of: name) {
        try addExportedName(nameID, at: offset)
      }
    }
    try expectKeyword(.from)
    let source = try parseModuleSpecifier()
    let attributes = try parseImportAttributes()
    try consumeSemicolon()
    let kind = JSNodeKind.exportAllDeclaration(
      exported: exported, source: source, attributes: attributes)
    return makeNode(kind, from: start)
  }

  /// `export { a, b as c }`, with or without `from "module"`.
  private mutating func parseExportNamed(from start: Int) throws(JSSyntaxError) -> JSNodeID {
    try advance()
    let mark = scratch.count
    var locals: [JSToken] = []
    while !isPunctuator(.rightBrace) {
      locals.append(token)
      scratch.append(try parseExportSpecifier())
      guard try eat(.comma) else { break }
    }
    try expect(.rightBrace)
    var source: JSNodeID?
    var attributes = JSNodeList.empty
    if try eatKeyword(.from) {
      source = try parseModuleSpecifier()
      attributes = try parseImportAttributes()
    } else {
      try noteLocalExports(locals)
    }
    try consumeSemicolon()
    let kind = JSNodeKind.exportNamedDeclaration(
      specifiers: finishList(from: mark), source: source, attributes: attributes)
    return makeNode(kind, from: start)
  }

  private mutating func parseExportSpecifier() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    let local = try parseModuleExportName()
    var exported = local
    if try eatKeyword(.as) {
      exported = try parseModuleExportName()
    }
    if let nameID = exportName(of: exported) {
      try addExportedName(nameID, at: self.start(of: exported))
    }
    return makeNode(.exportSpecifier(local: local, exported: exported), from: start)
  }

  /// Without `from`, each exported name is a binding of this module: it must be an identifier, and
  /// it must turn out to be declared.
  private mutating func noteLocalExports(_ locals: [JSToken]) throws(JSSyntaxError) {
    for local in locals {
      guard case .identifierName(let name) = local.kind else {
        throw syntaxError(
          "A string cannot name a local binding to export", at: local.start.utf8Offset)
      }
      try checkIdentifier(name, at: local.start.utf8Offset)
      let export = JSParserModuleState.LocalExport(
        name: intern(name.name), offset: local.start.utf8Offset)
      module.localExports.append(export)
    }
  }

  /// `export default` and a function, a class, or an expression. `default` has been consumed.
  private mutating func parseExportDefault(from start: Int) throws(JSSyntaxError) -> JSNodeID {
    try addExportedName(wellKnownNames.defaultExport, at: start)
    let declaration: JSNodeID
    switch keyword {
    case .class,
      nil where isPunctuator(.atSign):
      declaration = try parseClass(isDeclaration: true, allowsMissingName: true)
    case .function:
      declaration = try parseFunctionDeclaration(allowsMissingName: true)
    case .async where isAsyncFunctionStart:
      declaration = try parseFunctionDeclaration(isAsync: true, allowsMissingName: true)
    default:
      declaration = try parseAssignment()
      try consumeSemicolon()
    }
    return makeNode(.exportDefaultDeclaration(declaration: declaration), from: start)
  }

  /// - Throws: if `export { name }` names something the module does not declare.
  func checkLocalExports() throws(JSSyntaxError) {
    guard let scope = scopes.first else { return }
    for export in module.localExports {
      let isDeclared =
        scope.lexicalNames.contains(export.name) || scope.variableNames.contains(export.name)
        || scope.functionNames.contains(export.name)
      if !isDeclared {
        throw syntaxError("Export is not declared in the module", at: export.offset)
      }
    }
  }
}
