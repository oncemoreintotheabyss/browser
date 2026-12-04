import JSLexer

/// Statement: everything but loops and declarations.
extension JSParser {
  /// Statement: where a declaration is not allowed.
  mutating func parseStatement() throws(JSSyntaxError) -> JSNodeID {
    try checkStackDepth()
    let start = startOffset
    switch token.kind {
    case .punctuator(.leftBrace):
      return try parseBlockStatement()
    case .punctuator(.semicolon):
      try advance()
      return makeNode(.emptyStatement, from: start)
    case .identifierName:
      if let keyword, let statement = try parseKeywordStatement(keyword) {
        return statement
      }
      return try parseExpressionOrLabeledStatement()
    default:
      return try parseExpressionOrLabeledStatement()
    }
  }

  /// The statement `keyword` starts, or nil if it starts an expression statement here.
  private mutating func parseKeywordStatement(
    _ keyword: JSKeyword
  ) throws(JSSyntaxError) -> JSNodeID? {
    switch keyword {
    case .break, .continue: return try parseBreakOrContinue(isBreak: keyword == .break)
    case .debugger: return try parseDebuggerStatement()
    case .do: return try parseDoWhileStatement()
    case .for: return try parseForStatement()
    case .if: return try parseIfStatement()
    case .return: return try parseReturnStatement()
    case .switch: return try parseSwitchStatement()
    case .throw: return try parseThrowStatement()
    case .try: return try parseTryStatement()
    case .var: return try parseVariableStatement(kind: .var)
    case .while: return try parseWhileStatement()
    case .with: return try parseWithStatement()
    case .class, .const, .function:
      throw syntaxError("A declaration is not allowed where a single statement is expected")
    case .async where isAsyncFunctionStart:
      throw syntaxError("A declaration is not allowed where a single statement is expected")
    case .import where !isImportExpressionStart:
      throw syntaxError("An import declaration is only allowed at the top of a module")
    case .let where peekToken()?.kind == .punctuator(.leftBracket):
      throw syntaxError("A lexical declaration is not allowed where a statement is expected")
    default:
      return nil
    }
  }

  private mutating func parseExpressionOrLabeledStatement() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    let expression = isArgumentsLabelStart ? try parseLabelIdentifier() : try parseExpression()
    if let name = identifierName(of: expression), isPunctuator(.colon) {
      return try parseLabeledStatement(label: expression, name: name, from: start)
    }
    try consumeSemicolon()
    return makeNode(.expressionStatement(expression: expression, isDirective: false), from: start)
  }

  /// Whether the statement starts with the label `arguments:` where a reference to `arguments` is
  /// an error. A label is not a reference.
  private var isArgumentsLabelStart: Bool {
    guard context.contains(.forbidArguments), case .identifierName(let name) = token.kind,
      name.name == "arguments"
    else { return false }
    return peekToken()?.kind == .punctuator(.colon)
  }

  private mutating func parseLabeledStatement(
    label: JSNodeID, name: JSNameID, from start: Int
  ) throws(JSSyntaxError) -> JSNodeID {
    try advance()
    if labels.contains(where: { $0.name == name }) {
      throw syntaxError("Label has already been declared", at: start)
    }
    let isLoop = keyword == .do || keyword == .for || keyword == .while
    for index in labels.indices.reversed() {
      guard labels[index].statementStart == start else { break }
      labels[index].statementStart = startOffset
      labels[index].isLoop = isLoop
    }
    labels.append(JSParserLabel(name: name, isLoop: isLoop, statementStart: startOffset))
    let body: JSNodeID
    if isKeyword(.function) {
      if isStrict {
        throw syntaxError("A function declaration cannot be labeled in strict mode")
      }
      body = try parseFunctionDeclaration(allowsGenerator: false)
    } else {
      body = try parseStatement()
    }
    labels.removeLast()
    return makeNode(.labeledStatement(label: label, body: body), from: start)
  }

  /// A statement that is the body of another: it may not be a labeled function declaration.
  mutating func parseSubstatement() throws(JSSyntaxError) -> JSNodeID {
    let statement = try parseStatement()
    var body = statement
    while case .labeledStatement(_, let inner) = kind(of: body) {
      body = inner
    }
    if case .functionDeclaration = kind(of: body) {
      throw syntaxError("A labeled function declaration is not allowed here", at: start(of: body))
    }
    return statement
  }

  /// A block with a scope of its own.
  mutating func parseBlockStatement() throws(JSSyntaxError) -> JSNodeID {
    pushScope(.block)
    let block = try parseBlockBody()
    popScope()
    return block
  }

  /// `{ statements }`, declaring into the current scope.
  mutating func parseBlockBody() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try expect(.leftBrace)
    let mark = scratch.count
    while !isPunctuator(.rightBrace) {
      scratch.append(try parseStatementListItem())
    }
    try advance()
    return makeNode(.blockStatement(body: finishList(from: mark)), from: start)
  }

  private mutating func parseBreakOrContinue(isBreak: Bool) throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    var label: JSNodeID?
    if isIdentifierStart, !token.isPrecededByLineTerminator {
      let identifier = try parseLabelIdentifier()
      let name = identifierName(of: identifier)
      guard let target = labels.last(where: { $0.name == name }) else {
        throw syntaxError("Undefined label", at: self.start(of: identifier))
      }
      if !isBreak, !target.isLoop {
        throw syntaxError("'continue' needs the label of a loop", at: self.start(of: identifier))
      }
      label = identifier
    } else if (isBreak ? breakableDepth : iterationDepth) == 0 {
      throw syntaxError(
        isBreak ? "Illegal break statement" : "Illegal continue statement", at: start)
    }
    try consumeSemicolon()
    return makeNode(
      isBreak ? .breakStatement(label: label) : .continueStatement(label: label), from: start)
  }

  private mutating func parseDebuggerStatement() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    try consumeSemicolon()
    return makeNode(.debuggerStatement, from: start)
  }

  private mutating func parseIfStatement() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    try expect(.leftParenthesis)
    let test = try parseExpression()
    try expect(.rightParenthesis)
    let consequent = try parseIfBranch()
    let alternate = try eatKeyword(.else) ? try parseIfBranch() : nil
    let kind = JSNodeKind.ifStatement(test: test, consequent: consequent, alternate: alternate)
    return makeNode(kind, from: start)
  }

  /// A branch of `if`. In sloppy mode it may be a function declaration, as if in a block (Annex B).
  private mutating func parseIfBranch() throws(JSSyntaxError) -> JSNodeID {
    guard isKeyword(.function), !isStrict else { return try parseSubstatement() }
    pushScope(.block)
    let declaration = try parseFunctionDeclaration(allowsGenerator: false)
    popScope()
    return declaration
  }

  private mutating func parseReturnStatement() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    guard context.contains(.return) else {
      throw syntaxError("'return' is only allowed in a function")
    }
    try advance()
    var argument: JSNodeID?
    if !isPunctuator(.semicolon), !isPunctuator(.rightBrace), !isAtEndOfFile,
      !token.isPrecededByLineTerminator
    {
      argument = try parseExpression()
    }
    try consumeSemicolon()
    return makeNode(.returnStatement(argument: argument), from: start)
  }

  private mutating func parseThrowStatement() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    if token.isPrecededByLineTerminator {
      throw syntaxError("A line break is not allowed after 'throw'")
    }
    let argument = try parseExpression()
    try consumeSemicolon()
    return makeNode(.throwStatement(argument: argument), from: start)
  }

  private mutating func parseWithStatement() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    if isStrict {
      throw syntaxError("'with' is not allowed in strict mode")
    }
    try advance()
    try expect(.leftParenthesis)
    let object = try parseExpression()
    try expect(.rightParenthesis)
    let body = try parseSubstatement()
    return makeNode(.withStatement(object: object, body: body), from: start)
  }

  private mutating func parseSwitchStatement() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    try expect(.leftParenthesis)
    let discriminant = try parseExpression()
    try expect(.rightParenthesis)
    try expect(.leftBrace)
    pushScope(.block)
    let outerSwitchCaseScopeDepth = switchCaseScopeDepth
    switchCaseScopeDepth = scopes.count
    breakableDepth += 1
    let mark = scratch.count
    var hasDefault = false
    while !isPunctuator(.rightBrace) {
      scratch.append(try parseSwitchCase(hasDefault: &hasDefault))
    }
    try advance()
    breakableDepth -= 1
    switchCaseScopeDepth = outerSwitchCaseScopeDepth
    popScope()
    let kind = JSNodeKind.switchStatement(discriminant: discriminant, cases: finishList(from: mark))
    return makeNode(kind, from: start)
  }

  private mutating func parseSwitchCase(hasDefault: inout Bool) throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    var test: JSNodeID?
    if try eatKeyword(.case) {
      test = try parseExpression()
    } else {
      try expectKeyword(.default)
      if hasDefault {
        throw syntaxError("A switch statement has at most one default clause", at: start)
      }
      hasDefault = true
    }
    try expect(.colon)
    let mark = scratch.count
    while !isKeyword(.case), !isKeyword(.default), !isPunctuator(.rightBrace) {
      scratch.append(try parseStatementListItem())
    }
    return makeNode(.switchCase(test: test, consequent: finishList(from: mark)), from: start)
  }

  private mutating func parseTryStatement() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    let block = try parseBlockStatement()
    let handler = isKeyword(.catch) ? try parseCatchClause() : nil
    let finalizer = try eatKeyword(.finally) ? try parseBlockStatement() : nil
    if handler == nil, finalizer == nil {
      throw syntaxError("'try' needs a 'catch' or a 'finally'")
    }
    let kind = JSNodeKind.tryStatement(block: block, handler: handler, finalizer: finalizer)
    return makeNode(kind, from: start)
  }

  /// `catch (parameter) { }`. The parameter and the block's declarations share one scope.
  private mutating func parseCatchClause() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    pushScope(.block)
    var parameter: JSNodeID?
    if try eat(.leftParenthesis) {
      let target = try parseBindingTarget()
      if let name = identifierName(of: target) {
        try declare(name, as: .simpleCatchParameter, at: self.start(of: target))
      } else {
        try declareBoundNames(of: target, as: .lexical)
      }
      try expect(.rightParenthesis)
      parameter = target
    }
    let body = try parseBlockBody()
    popScope()
    return makeNode(.catchClause(parameter: parameter, body: body), from: start)
  }
}
