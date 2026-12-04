import JSLexer

/// Expression, AssignmentExpression, ConditionalExpression, and the binary operators.
extension JSParser {
  /// Expression: one or more AssignmentExpressions separated by commas.
  ///
  /// - Parameter propagatesCover: whether the caller may still reinterpret the result as a pattern,
  ///   and so takes over its pending cover grammar errors.
  mutating func parseExpression(propagatesCover: Bool = false) throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    let first = try parseAssignment(propagatesCover: propagatesCover)
    guard isPunctuator(.comma) else { return first }
    let mark = scratch.count
    scratch.append(first)
    while try eat(.comma) {
      scratch.append(try parseAssignment())
    }
    return makeNode(.sequenceExpression(expressions: finishList(from: mark)), from: start)
  }

  /// An expression where `in` is an operator whatever the context: inside brackets of any kind.
  mutating func parseExpressionAllowingIn() throws(JSSyntaxError) -> JSNodeID {
    let outerContext = context
    context.remove(.disallowIn)
    defer { context = outerContext }
    return try parseExpression()
  }

  /// An AssignmentExpression where `in` is an operator whatever the context.
  mutating func parseAssignmentAllowingIn(
    propagatesCover: Bool = false
  ) throws(JSSyntaxError) -> JSNodeID {
    let outerContext = context
    context.remove(.disallowIn)
    defer { context = outerContext }
    return try parseAssignment(propagatesCover: propagatesCover)
  }

  /// AssignmentExpression.
  mutating func parseAssignment(propagatesCover: Bool = false) throws(JSSyntaxError) -> JSNodeID {
    if context.contains(.yield), isKeyword(.yield) {
      return try parseYield()
    }
    let outerCover = cover
    cover = JSCoverState()
    let start = startOffset
    arrowAllowedOffset = start
    let left = try parseConditional()
    guard let assignmentOperator, !isArrowFunction(left) else {
      if propagatesCover {
        cover = outerCover.merged(with: cover)
      } else {
        try failIfCoverPending()
        cover = outerCover
      }
      return left
    }
    if assignmentOperator == .assign {
      try reinterpretAsAssignmentTarget(left)
    } else {
      try failIfCoverPending()
      try checkSimpleAssignmentTarget(left, allowsCalls: !assignmentOperator.isLogical)
    }
    cover = outerCover
    try advance()
    let right = try parseAssignment()
    let kind = JSNodeKind.assignmentExpression(
      operator: assignmentOperator, left: left, right: right)
    return makeNode(kind, from: start)
  }

  private mutating func parseYield() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    if context.contains(.parameters) {
      throw syntaxError("A yield expression is not allowed in formal parameters")
    }
    lastYieldOffset = start
    try advance()
    var argument: JSNodeID?
    var isDelegate = false
    if !token.isPrecededByLineTerminator {
      if try eat(.multiply) {
        isDelegate = true
        argument = try parseAssignment()
      } else if startsExpression {
        argument = try parseAssignment()
      }
    }
    return makeNode(.yieldExpression(argument: argument, isDelegate: isDelegate), from: start)
  }

  /// Whether `token` can be the first token of an expression.
  var startsExpression: Bool {
    switch token.kind {
    case .endOfFile, .regularExpressionLiteral:
      false
    case .identifierName:
      keyword != .in && keyword != .instanceof
    case .numericLiteral, .privateIdentifier, .stringLiteral:
      true
    case .template(let element):
      element.position == .head || element.position == .noSubstitution
    case .punctuator(let punctuator):
      switch punctuator {
      case .bitwiseNot, .decrement, .divide, .divideAssign, .increment, .leftBrace, .leftBracket,
        .leftParenthesis, .logicalNot, .minus, .plus:
        true
      default:
        false
      }
    }
  }

  /// ConditionalExpression.
  private mutating func parseConditional() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    let test = try parseBinary(minimumPrecedence: 0)
    guard isPunctuator(.questionMark), !isArrowFunction(test) else { return test }
    try consumeCoverOperand()
    try advance()
    let consequent = try parseAssignmentAllowingIn()
    try expect(.colon)
    let alternate = try parseAssignment()
    let kind = JSNodeKind.conditionalExpression(
      test: test, consequent: consequent, alternate: alternate)
    return makeNode(kind, from: start)
  }

  /// The binary operators, by precedence climbing: everything from `??` down to `**`.
  private mutating func parseBinary(minimumPrecedence: Int) throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    var left = try parseBinaryOperand(minimumPrecedence: minimumPrecedence)
    if isArrowFunction(left) { return left }
    while let operation = binaryOperation, operation.precedence >= minimumPrecedence {
      try consumeCoverOperand()
      let operatorOffset = startOffset
      try advance()
      let isRightAssociative = operation.precedence == JSBinaryOperation.exponentiationPrecedence
      let right = try parseBinary(
        minimumPrecedence: isRightAssociative ? operation.precedence : operation.precedence + 1)
      switch operation.operator {
      case .binary(let binaryOperator):
        if binaryOperator == .exponentiate {
          try checkExponentiationBase(left, at: operatorOffset)
        }
        left = makeNode(
          .binaryExpression(operator: binaryOperator, left: left, right: right), from: start)
      case .logical(let logicalOperator):
        if logicalOperator == .nullishCoalescing {
          try checkNullishOperand(left, at: operatorOffset)
          try checkNullishOperand(right, at: operatorOffset)
        }
        left = makeNode(
          .logicalExpression(operator: logicalOperator, left: left, right: right), from: start)
      }
    }
    return left
  }

  /// A UnaryExpression, or the `#name` of `#name in object`.
  private mutating func parseBinaryOperand(minimumPrecedence: Int) throws(JSSyntaxError) -> JSNodeID
  {
    guard case .privateIdentifier(let name) = token.kind else { return try parseUnary() }
    let start = startOffset
    try advance()
    guard minimumPrecedence <= JSBinaryOperation.relationalPrecedence, isKeyword(.in),
      !context.contains(.disallowIn)
    else {
      throw syntaxError("A private name is only an expression before 'in'", at: start)
    }
    let nameID = intern(name.name)
    recordPrivateNameReference(nameID, at: start)
    return makeNode(.privateName(name: nameID), from: start)
  }

  /// `-a ** b` is an error: the base of `**` may not be a unary expression without parentheses.
  private func checkExponentiationBase(_ base: JSNodeID, at offset: Int) throws(JSSyntaxError) {
    switch kind(of: base) {
    case .awaitExpression, .unaryExpression:
      throw syntaxError("A unary expression before '**' needs parentheses", at: offset)
    default:
      break
    }
  }

  /// `a ?? b || c` is an error: `??` does not mix with `||` or `&&` without parentheses.
  private func checkNullishOperand(_ operand: JSNodeID, at offset: Int) throws(JSSyntaxError) {
    guard case .logicalExpression(let logicalOperator, _, _) = kind(of: operand) else { return }
    if logicalOperator != .nullishCoalescing {
      throw syntaxError("'??' cannot be mixed with '||' or '&&' without parentheses", at: offset)
    }
  }

  /// An arrow function without parentheses around it: nothing may be applied to it.
  func isArrowFunction(_ nodeID: JSNodeID) -> Bool {
    if case .arrowFunctionExpression = kind(of: nodeID) { true } else { false }
  }
}
