import JSLexer

/// PrimaryExpression, and the other expressions that start with a keyword.
extension JSParser {
  mutating func parsePrimary() throws(JSSyntaxError) -> JSNodeID {
    switch token.kind {
    case .identifierName(let name): try parseWord(name)
    case .numericLiteral(let literal): try parseNumericLiteral(literal)
    case .stringLiteral(let literal): try parseStringLiteral(literal)
    case .template: try parseTemplate(isTagged: false)
    case .punctuator(.leftParenthesis): try parseParenthesized()
    case .punctuator(.leftBracket): try parseArrayLiteral()
    case .punctuator(.leftBrace): try parseObjectLiteral()
    case .punctuator(.atSign): try parseClass(isDeclaration: false)
    case .punctuator(.divide), .punctuator(.divideAssign): try parseRegularExpressionLiteral()
    case .endOfFile, .privateIdentifier, .punctuator, .regularExpressionLiteral:
      throw unexpectedToken()
    }
  }

  /// An expression that starts with a word: a keyword written without escapes, or an identifier.
  private mutating func parseWord(_ name: JSIdentifierName) throws(JSSyntaxError) -> JSNodeID {
    guard let keyword = name.keyword, !name.containsEscape else {
      return try parseIdentifierOrArrowFunction()
    }
    let start = startOffset
    switch keyword {
    case .async: return try parseAsyncPrimary()
    case .class: return try parseClass(isDeclaration: false)
    case .function: return try parseFunctionExpression(from: start, isAsync: false)
    case .import: return try parseImportExpression()
    case .new: return try parseNew()
    case .super: return try parseSuper()
    case .false, .null, .this, .true: return try parseKeywordLiteral(keyword)
    default: return try parseIdentifierOrArrowFunction()
    }
  }

  private mutating func parseKeywordLiteral(_ keyword: JSKeyword) throws(JSSyntaxError) -> JSNodeID
  {
    let start = startOffset
    try advance()
    switch keyword {
    case .false: return makeNode(.booleanLiteral(value: false), from: start)
    case .null: return makeNode(.nullLiteral, from: start)
    case .true: return makeNode(.booleanLiteral(value: true), from: start)
    default: return makeNode(.thisExpression, from: start)
    }
  }

  /// An identifier, or `name => body` where an arrow function may start.
  private mutating func parseIdentifierOrArrowFunction() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    let identifier = try parseIdentifierReference()
    guard start == arrowAllowedOffset, isPunctuator(.arrow) else { return identifier }
    let mark = scratch.count
    scratch.append(identifier)
    try reinterpretAsArrowParameters(from: mark)
    return try parseArrowFunction(from: start, parameterMark: mark, isAsync: false)
  }

  private mutating func parseSuper() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    switch punctuator {
    case .leftParenthesis:
      guard context.contains(.superCall) else {
        throw syntaxError("'super()' is only allowed in a derived class constructor", at: start)
      }
    case .dot, .leftBracket:
      guard context.contains(.superProperty) else {
        throw syntaxError("'super' is only allowed in a method", at: start)
      }
    default:
      throw unexpectedToken()
    }
    return makeNode(.superExpression, from: start)
  }

  /// `import(source)`, `import(source, options)`, the same with `import.defer`,
  /// `import.source(source)`, or `import.meta`.
  private mutating func parseImportExpression() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    var phase = JSImportPhase.evaluation
    if try eat(.dot) {
      if isPhaseName("source") { return try parseImportSourceCall(from: start) }
      if isPhaseName("defer") {
        phase = .defer
        try advance()
      } else {
        guard isKeyword(.meta) else { throw unexpectedToken() }
        guard isModule else {
          throw syntaxError("'import.meta' is only allowed in a module", at: start)
        }
        try advance()
        return makeNode(.metaProperty(.importMeta), from: start)
      }
    }
    try expect(.leftParenthesis)
    let source = try parseAssignmentAllowingIn()
    var options: JSNodeID?
    if try eat(.comma), !isPunctuator(.rightParenthesis) {
      options = try parseAssignmentAllowingIn()
      _ = try eat(.comma)
    }
    try expect(.rightParenthesis)
    return makeNode(
      .importExpression(source: source, options: options, phase: phase), from: start)
  }

  /// Whether the token after `import.` is `phase` (`source` or `defer`),
  /// written without escapes.
  ///
  /// Deferred import evaluation: <https://tc39.es/proposal-defer-import-eval/#sec-import-calls>
  private func isPhaseName(_ phase: String) -> Bool {
    guard case .identifierName(let name) = token.kind else { return false }
    return name.name == phase && !name.containsEscape
  }

  /// `import.source(source)`, after `import.`: one argument, no options and no
  /// trailing comma.
  ///
  /// Source phase imports: <https://tc39.es/proposal-source-phase-imports/#sec-import-calls>
  private mutating func parseImportSourceCall(from start: Int) throws(JSSyntaxError) -> JSNodeID {
    try advance()
    try expect(.leftParenthesis)
    let source = try parseAssignmentAllowingIn()
    try expect(.rightParenthesis)
    return makeNode(.importExpression(source: source, options: nil, phase: .source), from: start)
  }

  // MARK: Literals

  private mutating func parseNumericLiteral(
    _ literal: JSNumericLiteral
  ) throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    if isStrict, literal.notation == .legacyOctal || literal.notation == .nonOctalDecimal {
      throw syntaxError("Legacy octal literals are not allowed in strict mode")
    }
    try advance()
    switch literal.value {
    case .bigInt(let digits):
      return makeNode(.bigIntLiteral(digits: tree.appendName(digits)), from: start)
    case .number(let value):
      return makeNode(.numberLiteral(value: value), from: start)
    }
  }

  private mutating func parseStringLiteral(
    _ literal: JSStringLiteral
  ) throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    if isStrict, literal.containsLegacyOctalEscape {
      throw syntaxError("Legacy octal escapes are not allowed in strict mode")
    }
    try advance()
    return makeNode(.stringLiteral(value: tree.appendString(literal.value)), from: start)
  }

  /// A property key that is a literal: a string, a number, or a BigInt.
  mutating func parseLiteralPropertyKey() throws(JSSyntaxError) -> JSNodeID {
    switch token.kind {
    case .numericLiteral(let literal): try parseNumericLiteral(literal)
    case .stringLiteral(let literal): try parseStringLiteral(literal)
    default: throw unexpectedToken()
    }
  }

  private mutating func parseRegularExpressionLiteral() throws(JSSyntaxError) -> JSNodeID {
    try rescan(goal: .inputElementRegExp)
    guard case .regularExpressionLiteral(let literal) = token.kind else {
      throw unexpectedToken()
    }
    let start = startOffset
    try validateRegularExpression(literal, at: start)
    try advance()
    // The tree keeps the pattern as a `String` for now, which turns a lone surrogate into U+FFFD
    // (#3695).
    let pattern = String(decoding: literal.body, as: UTF16.self)
    let kind = JSNodeKind.regularExpressionLiteral(
      pattern: tree.appendName(pattern), flags: tree.appendName(literal.flags))
    return makeNode(kind, from: start)
  }

  /// A template literal. A tagged template may have pieces with invalid escapes.
  mutating func parseTemplate(isTagged: Bool) throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    let mark = scratch.count
    var expressions: [JSNodeID] = []
    while true {
      guard case .template(let element) = token.kind else { throw unexpectedToken() }
      let elementStart = startOffset
      if !isTagged, element.cooked == nil {
        throw syntaxError("Invalid escape sequence in template")
      }
      try advance()
      let isTail = !element.position.isFollowedBySubstitution
      let kind = JSNodeKind.templateElement(
        cooked: element.cooked.map { tree.appendString($0) },
        raw: tree.appendString(element.raw),
        isTail: isTail)
      scratch.append(makeNode(kind, from: elementStart))
      if isTail { break }
      expressions.append(try parseExpressionAllowingIn())
      guard isPunctuator(.rightBrace) else { throw unexpectedToken() }
      try rescan(goal: .inputElementTemplateTail)
    }
    let quasis = finishList(from: mark)
    let kind = JSNodeKind.templateLiteral(
      quasis: quasis, expressions: tree.appendList(expressions[...]))
    return makeNode(kind, from: start)
  }
}
