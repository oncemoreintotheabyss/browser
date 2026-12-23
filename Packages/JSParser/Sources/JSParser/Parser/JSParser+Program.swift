import JSLexer

/// Script, Module, directive prologues, and StatementListItem.
extension JSParser {
  mutating func parseProgram() throws(JSSyntaxError) -> JSSyntaxTree {
    try advance()
    context = isModule ? [.await, .strict] : evalOptions?.context ?? []
    pushScope(isModule ? .module : .function)
    let mark = scratch.count
    _ = try parseDirectivePrologue()
    while !isAtEndOfFile {
      scratch.append(try parseStatementListItem())
    }
    try checkLocalExports()
    try checkPrivateNamesAreDeclared()
    previousEndOffset = token.endOffset
    let kind = JSNodeKind.program(
      body: finishList(from: mark), sourceType: sourceType, isStrict: isStrict)
    tree.root = makeNode(kind, from: 0)
    return tree
  }

  private static let useStrict = Array("use strict".utf16)

  /// The directive prologue of a function body or a Script: the string literal statements it starts
  /// with, pushed on `scratch`. A `"use strict"` directive makes the code strict from there on.
  ///
  /// - Returns: whether there is a `"use strict"` directive.
  mutating func parseDirectivePrologue() throws(JSSyntaxError) -> Bool {
    var hasUseStrict = false
    var legacyOctalOffset: Int?
    while case .stringLiteral(let literal) = token.kind {
      let start = startOffset
      let isUseStrict = token.endOffset - start == 12 && literal.value == Self.useStrict
      let statement = try parseStatement()
      scratch.append(statement)
      guard case .expressionStatement(let expression, _) = kind(of: statement),
        case .stringLiteral = kind(of: expression)
      else { break }
      tree.replaceKind(
        of: statement, with: .expressionStatement(expression: expression, isDirective: true))
      if literal.containsLegacyOctalEscape, legacyOctalOffset == nil {
        legacyOctalOffset = start
      }
      if isUseStrict {
        hasUseStrict = true
        context.insert(.strict)
      }
    }
    if hasUseStrict, let legacyOctalOffset {
      throw syntaxError(
        "Legacy octal escapes are not allowed in strict mode", at: legacyOctalOffset)
    }
    return hasUseStrict
  }

  /// StatementListItem: a statement or a declaration. At the top of a Module, also an import or an
  /// export.
  mutating func parseStatementListItem() throws(JSSyntaxError) -> JSNodeID {
    if isPunctuator(.atSign) { return try parseClass(isDeclaration: true) }
    guard let keyword else { return try parseStatement() }
    switch keyword {
    case .class:
      return try parseClass(isDeclaration: true)
    case .const:
      return try parseVariableStatement(kind: .const)
    case .function:
      return try parseFunctionDeclaration()
    case .let where isLetDeclarationStart:
      return try parseVariableStatement(kind: .let)
    case .async where isAsyncFunctionStart:
      return try parseFunctionDeclaration(isAsync: true)
    case .export where isAtModuleTopLevel:
      return try parseExportDeclaration()
    case .import where isAtModuleTopLevel && !isImportExpressionStart:
      return try parseImportDeclaration()
    case .await, .using:
      if let kind = usingDeclarationKind {
        return try parseUsingDeclaration(kind: kind)
      }
      return try parseStatement()
    default:
      return try parseStatement()
    }
  }

  var isAtModuleTopLevel: Bool { isModule && scopes.count == 1 }

  /// Whether `token`, which is `let`, starts a declaration: a name, `[`, or `{` follows.
  var isLetDeclarationStart: Bool {
    guard let next = peekToken() else { return false }
    switch next.kind {
    case .identifierName(let name): return name.keyword?.reservation != .always
    case .punctuator(.leftBrace), .punctuator(.leftBracket): return true
    default: return false
    }
  }

  /// Whether `token`, which is `async`, is followed on the same line by `function`.
  var isAsyncFunctionStart: Bool {
    guard let next = peekToken(), !next.isPrecededByLineTerminator,
      case .identifierName(let name) = next.kind
    else { return false }
    return name.keyword == .function && !name.containsEscape
  }

  /// Whether `token`, which is `import`, starts `import(...)` or `import.meta`.
  var isImportExpressionStart: Bool {
    switch peekToken()?.kind {
    case .punctuator(.dot), .punctuator(.leftParenthesis): true
    default: false
    }
  }
}
