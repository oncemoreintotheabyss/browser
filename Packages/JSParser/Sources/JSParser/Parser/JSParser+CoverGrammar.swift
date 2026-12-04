import JSLexer

/// The two cover grammars that start with `(`: CoverParenthesizedExpressionAndArrowParameterList and
/// CoverCallExpressionAndAsyncArrowHead. Both are parsed as expressions and reinterpreted as
/// parameters if `=>` follows.
extension JSParser {
  /// `(expression)`, or the parameters and body of an arrow function.
  mutating func parseParenthesized() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    let canBeArrowFunction = start == arrowAllowedOffset
    let outerContext = context
    let outerCover = cover
    context.remove(.disallowIn)
    cover = JSCoverState()
    try advance()
    let mark = scratch.count
    var arrowOnlyOffset: Int?
    while !isPunctuator(.rightParenthesis) {
      if isPunctuator(.ellipsis) {
        arrowOnlyOffset = arrowOnlyOffset ?? startOffset
        scratch.append(try parseRestParameter())
        break
      }
      scratch.append(try parseAssignment(propagatesCover: true))
      guard try eat(.comma) else { break }
      if isPunctuator(.rightParenthesis) {
        arrowOnlyOffset = arrowOnlyOffset ?? previousEndOffset - 1
      }
    }
    if scratch.count == mark {
      arrowOnlyOffset = startOffset
    }
    try expect(.rightParenthesis)
    context = outerContext
    if canBeArrowFunction, isPunctuator(.arrow) {
      try checkArrowParameters(from: start, isAsync: false)
      cover = outerCover
      try reinterpretAsArrowParameters(from: mark)
      return try parseArrowFunction(from: start, parameterMark: mark, isAsync: false)
    }
    if let arrowOnlyOffset {
      throw syntaxError("Unexpected token", at: arrowOnlyOffset)
    }
    cover = outerCover.merged(with: cover)
    return finishParenthesized(from: start, mark: mark)
  }

  private mutating func finishParenthesized(from start: Int, mark: Int) -> JSNodeID {
    var expression = scratch[mark]
    if scratch.count - mark > 1 {
      let sequenceStart = self.start(of: expression)
      let sequenceEnd = tree[scratch[scratch.count - 1]].range.end
      let range = JSSourceRange(start: UInt32(sequenceStart), end: sequenceEnd)
      let kind = JSNodeKind.sequenceExpression(expressions: finishList(from: mark))
      expression = tree.append(JSNode(kind: kind, range: range))
    } else {
      scratch.removeLast()
    }
    return makeNode(.parenthesizedExpression(expression: expression), from: start)
  }

  /// `...target` as the last arrow function parameter.
  private mutating func parseRestParameter() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    let argument = try parseBindingTarget()
    return makeNode(.restElement(argument: argument), from: start)
  }

  /// An expression starting with the word `async`: an async function, an async arrow function, a
  /// call of something named `async`, or just that name.
  mutating func parseAsyncPrimary() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    let canBeArrowFunction = start == arrowAllowedOffset
    guard let (next, afterNext) = peekTwoTokens(), !next.isPrecededByLineTerminator else {
      return try parseAsyncIdentifier(from: start)
    }
    switch next.kind {
    case .identifierName(let name) where name.keyword == .function && !name.containsEscape:
      try advance()
      return try parseFunctionExpression(from: start, isAsync: true)
    case .identifierName where canBeArrowFunction && afterNext.kind == .punctuator(.arrow):
      try advance()
      let mark = scratch.count
      let outerContext = context
      context.insert(.await)
      let parameter = try parseBindingIdentifier()
      context = outerContext
      scratch.append(parameter)
      return try parseArrowFunction(from: start, parameterMark: mark, isAsync: true)
    case .punctuator(.leftParenthesis) where canBeArrowFunction:
      return try parseAsyncCallOrArrowFunction(from: start)
    default:
      return try parseAsyncIdentifier(from: start)
    }
  }

  /// `async` as a plain identifier, which may still be the one parameter of `async => body`.
  private mutating func parseAsyncIdentifier(from start: Int) throws(JSSyntaxError) -> JSNodeID {
    let identifier = try parseIdentifierReference()
    guard start == arrowAllowedOffset, isPunctuator(.arrow) else { return identifier }
    let mark = scratch.count
    scratch.append(identifier)
    try reinterpretAsArrowParameters(from: mark)
    return try parseArrowFunction(from: start, parameterMark: mark, isAsync: false)
  }

  /// `async (arguments)`: a call, unless `=>` follows on the same line.
  private mutating func parseAsyncCallOrArrowFunction(
    from start: Int
  ) throws(JSSyntaxError) -> JSNodeID {
    let callee = try parseIdentifierReference()
    let outerCover = cover
    cover = JSCoverState()
    try advance()
    let mark = scratch.count
    while !isPunctuator(.rightParenthesis) {
      let argument = try parseArgument(propagatesCover: true)
      scratch.append(argument)
      guard try eat(.comma) else { break }
      if case .spreadElement = kind(of: argument), cover.patternErrorOffset == nil {
        cover.patternErrorOffset = previousEndOffset - 1
      }
    }
    try expect(.rightParenthesis)
    if isPunctuator(.arrow), !token.isPrecededByLineTerminator {
      try checkArrowParameters(from: start, isAsync: true)
      cover = outerCover
      try reinterpretAsArrowParameters(from: mark)
      return try parseArrowFunction(from: start, parameterMark: mark, isAsync: true)
    }
    try failIfCoverPending()
    cover = outerCover
    let kind = JSNodeKind.callExpression(
      callee: callee, arguments: finishList(from: mark), isOptional: false)
    return makeNode(kind, from: start)
  }

  /// The early errors of arrow parameters that were parsed as an expression starting at `start`.
  private func checkArrowParameters(from start: Int, isAsync: Bool) throws(JSSyntaxError) {
    if let offset = cover.patternErrorOffset {
      throw syntaxError("A rest parameter must be last", at: offset)
    }
    if lastYieldOffset >= start {
      throw syntaxError("A yield expression is not allowed in parameters", at: lastYieldOffset)
    }
    if lastAwaitOffset >= start {
      throw syntaxError("An await expression is not allowed in parameters", at: lastAwaitOffset)
    }
    if isAsync, lastAwaitIdentifierOffset >= start {
      throw syntaxError(
        "'await' is not allowed in async arrow function parameters", at: lastAwaitIdentifierOffset)
    }
  }
}
