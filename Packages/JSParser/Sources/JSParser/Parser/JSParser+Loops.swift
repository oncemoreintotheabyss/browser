import JSLexer

/// The iteration statements: `do-while`, `while`, `for`, `for-in`, `for-of`, and `for await`.
extension JSParser {
  /// The body of a loop: `break` and `continue` are allowed in it.
  private mutating func parseLoopBody() throws(JSSyntaxError) -> JSNodeID {
    breakableDepth += 1
    iterationDepth += 1
    let body = try parseSubstatement()
    breakableDepth -= 1
    iterationDepth -= 1
    return body
  }

  mutating func parseDoWhileStatement() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    let body = try parseLoopBody()
    try expectKeyword(.while)
    try expect(.leftParenthesis)
    let test = try parseExpression()
    try expect(.rightParenthesis)
    _ = try eat(.semicolon)
    return makeNode(.doWhileStatement(body: body, test: test), from: start)
  }

  mutating func parseWhileStatement() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    try expect(.leftParenthesis)
    let test = try parseExpression()
    try expect(.rightParenthesis)
    let body = try parseLoopBody()
    return makeNode(.whileStatement(test: test, body: body), from: start)
  }

  mutating func parseForStatement() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    var isAwait = false
    if isKeyword(.await) {
      guard context.contains(.await) else { throw unexpectedToken() }
      try advance()
      isAwait = true
    }
    try expect(.leftParenthesis)
    pushScope(.block)
    let statement = try parseForHead(from: start, isAwait: isAwait)
    popScope()
    return statement
  }

  /// What is inside the parentheses of `for`, and the body. `token` is the first token inside.
  private mutating func parseForHead(from start: Int, isAwait: Bool) throws(JSSyntaxError)
    -> JSNodeID
  {
    switch keyword {
    case .var:
      return try parseForDeclaration(kind: .var, from: start, isAwait: isAwait)
    case .const:
      return try parseForDeclaration(kind: .const, from: start, isAwait: isAwait)
    case .let where isLetDeclarationStart:
      return try parseForDeclaration(kind: .let, from: start, isAwait: isAwait)
    case .await, .using:
      if let kind = usingDeclarationKindInForHead {
        return try parseForDeclaration(kind: kind, from: start, isAwait: isAwait)
      }
    default:
      break
    }
    if try eat(.semicolon) {
      return try parseForRest(from: start, initializer: nil, isAwait: isAwait)
    }
    return try parseForExpressionHead(from: start, isAwait: isAwait)
  }

  /// A `for` statement that starts with a declaration.
  private mutating func parseForDeclaration(
    kind: JSVariableKind, from start: Int, isAwait: Bool
  ) throws(JSSyntaxError) -> JSNodeID {
    let declarationStart = startOffset
    try advance()
    if kind == .awaitUsing { try advance() }
    let mark = scratch.count
    context.insert(.disallowIn)
    let first = try parseVariableDeclarator(kind: kind, isForHead: true)
    scratch.append(first)
    if isKeyword(.of) || isKeyword(.in) {
      context.remove(.disallowIn)
      try checkForInOfDeclarator(first, kind: kind)
      let declarations = finishList(from: mark)
      let declaration = makeNode(
        .variableDeclaration(kind: kind, declarations: declarations), from: declarationStart)
      return try parseForInOfRest(from: start, left: declaration, isAwait: isAwait)
    }
    while try eat(.comma) {
      scratch.append(try parseVariableDeclarator(kind: kind, isForHead: false))
    }
    context.remove(.disallowIn)
    let declarations = finishList(from: mark)
    let declaration = makeNode(
      .variableDeclaration(kind: kind, declarations: declarations), from: declarationStart)
    try expect(.semicolon)
    return try parseForRest(from: start, initializer: declaration, isAwait: isAwait)
  }

  /// The declarator of `for (declaration in/of ...)` has no initializer, except that Annex B allows
  /// `for (var name = value in object)` in sloppy mode.
  private func checkForInOfDeclarator(
    _ declarator: JSNodeID, kind: JSVariableKind
  ) throws(JSSyntaxError) {
    guard case .variableDeclarator(let target, let initializer) = self.kind(of: declarator) else {
      return
    }
    if isKeyword(.of), kind == .var {
      var names: [JSNodeID] = []
      collectBoundNames(of: target, into: &names)
      for name in names {
        if let nameID = identifierName(of: name), isSimpleCatchParameterInScope(nameID) {
          throw syntaxError("Identifier has already been declared", at: start(of: name))
        }
      }
    }
    if isKeyword(.in), kind == .using || kind == .awaitUsing {
      throw syntaxError("A using declaration is not allowed in a for-in statement")
    }
    guard initializer != nil else { return }
    let isAnnexBException =
      isKeyword(.in) && kind == .var && !isStrict && identifierName(of: target) != nil
    if !isAnnexBException {
      throw syntaxError("A for-in or for-of declaration cannot have an initializer")
    }
  }

  /// A `for` statement that starts with an expression, which `in` or `of` makes a target.
  private mutating func parseForExpressionHead(
    from start: Int, isAwait: Bool
  ) throws(JSSyntaxError) -> JSNodeID {
    let startsWithLet = isKeyword(.let)
    let startsWithAsyncOf = isKeyword(.async) && isKeywordNext(.of)
    let outerCover = cover
    cover = JSCoverState()
    context.insert(.disallowIn)
    let expression = try parseExpression(propagatesCover: true)
    context.remove(.disallowIn)
    if isKeyword(.of) || isKeyword(.in) {
      if isKeyword(.of), startsWithLet || (startsWithAsyncOf && !isAwait) {
        throw syntaxError("A for-of statement cannot start with 'let' or 'async of'")
      }
      try reinterpretAsAssignmentTarget(expression)
      cover = outerCover
      return try parseForInOfRest(from: start, left: expression, isAwait: isAwait)
    }
    try failIfCoverPending()
    cover = outerCover
    try expect(.semicolon)
    return try parseForRest(from: start, initializer: expression, isAwait: isAwait)
  }

  func isKeywordNext(_ keyword: JSKeyword) -> Bool {
    guard case .identifierName(let name) = peekToken()?.kind else { return false }
    return name.keyword == keyword && !name.containsEscape
  }

  /// `in object)` or `of iterable)`, and the body.
  private mutating func parseForInOfRest(
    from start: Int, left: JSNodeID, isAwait: Bool
  ) throws(JSSyntaxError) -> JSNodeID {
    if try eatKeyword(.of) {
      let right = try parseAssignment()
      try expect(.rightParenthesis)
      let body = try parseLoopBody()
      let kind = JSNodeKind.forOfStatement(left: left, right: right, body: body, isAwait: isAwait)
      return makeNode(kind, from: start)
    }
    if isAwait {
      throw syntaxError("'for await' needs 'of'")
    }
    try advance()
    let right = try parseExpression()
    try expect(.rightParenthesis)
    let body = try parseLoopBody()
    return makeNode(.forInStatement(left: left, right: right, body: body), from: start)
  }

  /// `test; update)` and the body. The first `;` has been consumed.
  private mutating func parseForRest(
    from start: Int, initializer: JSNodeID?, isAwait: Bool
  ) throws(JSSyntaxError) -> JSNodeID {
    if isAwait {
      throw syntaxError("'for await' needs 'of'")
    }
    let test = isPunctuator(.semicolon) ? nil : try parseExpression()
    try expect(.semicolon)
    let update = isPunctuator(.rightParenthesis) ? nil : try parseExpression()
    try expect(.rightParenthesis)
    let body = try parseLoopBody()
    let kind = JSNodeKind.forStatement(
      initializer: initializer, test: test, update: update, body: body)
    return makeNode(kind, from: start)
  }
}
