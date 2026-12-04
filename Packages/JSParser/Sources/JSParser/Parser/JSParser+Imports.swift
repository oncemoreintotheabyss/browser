import JSLexer

/// What is checked once the whole program has been parsed.
struct JSParserModuleState {
  /// A name `export { name }` exports from this module's own bindings.
  struct LocalExport {
    var name: JSNameID
    var offset: Int
  }

  var exportedNames: Set<JSNameID> = []

  var localExports: [LocalExport] = []

  /// Uses of `#name` outside every class that declares it.
  var undeclaredPrivateNames: [JSParserClassState.Reference] = []
}

/// Import declarations, and what imports and exports share.
extension JSParser {
  /// ImportDeclaration. `token` is `import`.
  mutating func parseImportDeclaration() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    let mark = scratch.count
    var hasClause = true
    if case .stringLiteral = token.kind { hasClause = false }
    if hasClause {
      try parseImportClause()
      try expectKeyword(.from)
    }
    let source = try parseModuleSpecifier()
    let attributes = try parseImportAttributes()
    try consumeSemicolon()
    let kind = JSNodeKind.importDeclaration(
      specifiers: finishList(from: mark), source: source, attributes: attributes)
    return makeNode(kind, from: start)
  }

  /// ImportClause: a default binding, a namespace, named imports, or a default and one of the others.
  private mutating func parseImportClause() throws(JSSyntaxError) {
    if case .identifierName = token.kind {
      let start = startOffset
      let local = try parseImportedBinding()
      scratch.append(makeNode(.importDefaultSpecifier(local: local), from: start))
      guard try eat(.comma) else { return }
    }
    let start = startOffset
    if try eat(.multiply) {
      try expectKeyword(.as)
      let local = try parseImportedBinding()
      scratch.append(makeNode(.importNamespaceSpecifier(local: local), from: start))
      return
    }
    try expect(.leftBrace)
    while !isPunctuator(.rightBrace) {
      scratch.append(try parseImportSpecifier())
      guard try eat(.comma) else { break }
    }
    try expect(.rightBrace)
  }

  private mutating func parseImportedBinding() throws(JSSyntaxError) -> JSNodeID {
    let local = try parseBindingIdentifier()
    try declareBoundNames(of: local, as: .lexical)
    return local
  }

  /// ImportSpecifier: `name`, `name as local`, or `"string name" as local`.
  private mutating func parseImportSpecifier() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    guard case .identifierName(let name) = token.kind else {
      let imported = try parseModuleExportName()
      try expectKeyword(.as)
      let local = try parseImportedBinding()
      return makeNode(.importSpecifier(imported: imported, local: local), from: start)
    }
    let imported = try parseIdentifierName()
    if try eatKeyword(.as) {
      let local = try parseImportedBinding()
      return makeNode(.importSpecifier(imported: imported, local: local), from: start)
    }
    try checkIdentifier(name, at: start)
    let node = tree[imported]
    if let nameID = identifierName(of: imported) {
      try checkBindingName(nameID, at: start)
    }
    let local = tree.append(node)
    try declareBoundNames(of: local, as: .lexical)
    return makeNode(.importSpecifier(imported: imported, local: local), from: start)
  }

  /// ModuleExportName: an identifier name, or a string literal without lone surrogates.
  mutating func parseModuleExportName() throws(JSSyntaxError) -> JSNodeID {
    guard case .stringLiteral(let literal) = token.kind else { return try parseIdentifierName() }
    if !Self.isWellFormedUnicode(literal.value) {
      throw syntaxError("A module export name must be well-formed Unicode")
    }
    return try parseLiteralPropertyKey()
  }

  static func isWellFormedUnicode(_ codeUnits: [UInt16]) -> Bool {
    var index = 0
    while index < codeUnits.count {
      let codeUnit = codeUnits[index]
      if UTF16.isTrailSurrogate(codeUnit) { return false }
      if UTF16.isLeadSurrogate(codeUnit) {
        guard index + 1 < codeUnits.count, UTF16.isTrailSurrogate(codeUnits[index + 1]) else {
          return false
        }
        index += 1
      }
      index += 1
    }
    return true
  }

  /// The string after `from`, or the whole of `import "module"`.
  mutating func parseModuleSpecifier() throws(JSSyntaxError) -> JSNodeID {
    guard case .stringLiteral = token.kind else { throw unexpectedToken() }
    return try parseLiteralPropertyKey()
  }

  /// WithClause: `with { key: "value" }` after a module specifier.
  mutating func parseImportAttributes() throws(JSSyntaxError) -> JSNodeList {
    guard try eatKeyword(.with) else { return .empty }
    try expect(.leftBrace)
    let mark = scratch.count
    var keys: Set<String> = []
    while !isPunctuator(.rightBrace) {
      let start = startOffset
      let keyText: String
      switch token.kind {
      case .identifierName(let name): keyText = name.name
      case .stringLiteral(let literal): keyText = String(decoding: literal.value, as: UTF16.self)
      default: throw unexpectedToken()
      }
      if !keys.insert(keyText).inserted {
        throw syntaxError("Duplicate import attribute key")
      }
      let key = try parseModuleExportName()
      try expect(.colon)
      let value = try parseModuleSpecifier()
      scratch.append(makeNode(.importAttribute(key: key, value: value), from: start))
      guard try eat(.comma) else { break }
    }
    try expect(.rightBrace)
    return finishList(from: mark)
  }
}
