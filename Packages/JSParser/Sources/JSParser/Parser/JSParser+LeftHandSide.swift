import JSLexer

/// UnaryExpression, UpdateExpression, and LeftHandSideExpression: member access, calls, `new`, and
/// optional chains.
extension JSParser {
  /// UnaryExpression.
  mutating func parseUnary() throws(JSSyntaxError) -> JSNodeID {
    try checkStackDepth()
    let start = startOffset
    if let unaryOperator {
      try advance()
      let argument = try parseUnary()
      if unaryOperator == .delete {
        try checkDeleteArgument(argument, at: start)
      }
      return makeNode(.unaryExpression(operator: unaryOperator, argument: argument), from: start)
    }
    if context.contains(.await), isKeyword(.await) {
      return try parseAwait()
    }
    return try parseUpdate()
  }

  private mutating func parseAwait() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    if context.contains(.parameters) {
      throw syntaxError("An await expression is not allowed in formal parameters")
    }
    lastAwaitOffset = start
    try advance()
    let argument = try parseUnary()
    return makeNode(.awaitExpression(argument: argument), from: start)
  }

  /// `delete name` is an error in strict mode code, and `delete object.#name` always.
  private func checkDeleteArgument(_ argument: JSNodeID, at offset: Int) throws(JSSyntaxError) {
    switch kind(of: argument) {
    case .parenthesizedExpression(let expression), .chainExpression(let expression):
      try checkDeleteArgument(expression, at: offset)
    case .identifier where isStrict:
      throw syntaxError("Deleting an identifier is not allowed in strict mode", at: offset)
    case .memberExpression(_, let property, _, _):
      if case .privateName = kind(of: property) {
        throw syntaxError("A private field cannot be deleted", at: offset)
      }
    default:
      break
    }
  }

  /// UpdateExpression: `++a`, `a++`, or a LeftHandSideExpression.
  private mutating func parseUpdate() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    if let updateOperator {
      try advance()
      let argument = try parseUnary()
      try checkSimpleAssignmentTarget(argument, allowsCalls: true)
      let kind = JSNodeKind.updateExpression(
        operator: updateOperator, argument: argument, isPrefix: true)
      return makeNode(kind, from: start)
    }
    let expression = try parseLeftHandSide()
    guard let updateOperator, !token.isPrecededByLineTerminator, !isArrowFunction(expression)
    else { return expression }
    try consumeCoverOperand()
    try checkSimpleAssignmentTarget(expression, allowsCalls: true)
    try advance()
    let kind = JSNodeKind.updateExpression(
      operator: updateOperator, argument: expression, isPrefix: false)
    return makeNode(kind, from: start)
  }

  /// LeftHandSideExpression.
  mutating func parseLeftHandSide() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    let expression = try parsePrimary()
    if isArrowFunction(expression) { return expression }
    return try parseSuffixes(of: expression, from: start, allowsCalls: true)
  }

  /// `new.target`, or `new` with a callee and maybe arguments.
  mutating func parseNew() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    try advance()
    if try eat(.dot) {
      guard isKeyword(.target) else { throw unexpectedToken() }
      guard context.contains(.newTarget) else {
        throw syntaxError("'new.target' is only allowed in a function", at: start)
      }
      try advance()
      return makeNode(.metaProperty(.newTarget), from: start)
    }
    let calleeStart = startOffset
    if isKeyword(.super), peekToken()?.kind == .punctuator(.leftParenthesis) {
      throw unexpectedToken()
    }
    let primary = try parsePrimary()
    if case .importExpression = kind(of: primary) {
      throw syntaxError("'new' cannot be applied to 'import()'", at: calleeStart)
    }
    let callee = try parseSuffixes(of: primary, from: calleeStart, allowsCalls: false)
    let arguments = isPunctuator(.leftParenthesis) ? try parseArguments() : .empty
    return makeNode(.newExpression(callee: callee, arguments: arguments), from: start)
  }

  /// Everything that can follow a primary expression: `.name`, `[key]`, `(arguments)`, a template,
  /// and their `?.` forms.
  mutating func parseSuffixes(
    of base: JSNodeID, from start: Int, allowsCalls: Bool
  ) throws(JSSyntaxError) -> JSNodeID {
    var expression = base
    var isInChain = false
    while let next = try parseSuffix(
      of: expression, from: start, allowsCalls: allowsCalls, isInChain: &isInChain)
    {
      expression = next
    }
    return isInChain ? makeNode(.chainExpression(expression: expression), from: start) : expression
  }

  private mutating func parseSuffix(
    of object: JSNodeID, from start: Int, allowsCalls: Bool, isInChain: inout Bool
  ) throws(JSSyntaxError) -> JSNodeID? {
    switch token.kind {
    case .punctuator(.dot):
      try consumeCoverOperand()
      try advance()
      return try parseMemberName(of: object, from: start, isOptional: false)
    case .punctuator(.leftBracket):
      try consumeCoverOperand()
      return try parseComputedMember(of: object, from: start, isOptional: false)
    case .punctuator(.leftParenthesis) where allowsCalls:
      try consumeCoverOperand()
      let arguments = try parseArguments()
      let kind = JSNodeKind.callExpression(callee: object, arguments: arguments, isOptional: false)
      return makeNode(kind, from: start)
    case .punctuator(.optionalChaining):
      guard allowsCalls else { throw unexpectedToken() }
      try consumeCoverOperand()
      isInChain = true
      try advance()
      return try parseOptionalSuffix(of: object, from: start)
    case .template:
      if isInChain {
        throw syntaxError("A tagged template is not allowed in an optional chain")
      }
      try consumeCoverOperand()
      let quasi = try parseTemplate(isTagged: true)
      return makeNode(.taggedTemplateExpression(tag: object, quasi: quasi), from: start)
    default:
      return nil
    }
  }

  /// What follows `?.`: a name, `[key]`, or `(arguments)`.
  private mutating func parseOptionalSuffix(
    of object: JSNodeID, from start: Int
  ) throws(JSSyntaxError) -> JSNodeID {
    switch token.kind {
    case .punctuator(.leftBracket):
      return try parseComputedMember(of: object, from: start, isOptional: true)
    case .punctuator(.leftParenthesis):
      let arguments = try parseArguments()
      let kind = JSNodeKind.callExpression(callee: object, arguments: arguments, isOptional: true)
      return makeNode(kind, from: start)
    case .template:
      throw syntaxError("A tagged template is not allowed in an optional chain")
    default:
      return try parseMemberName(of: object, from: start, isOptional: true)
    }
  }

  private mutating func parseMemberName(
    of object: JSNodeID, from start: Int, isOptional: Bool
  ) throws(JSSyntaxError) -> JSNodeID {
    let property: JSNodeID
    if case .privateIdentifier = token.kind {
      if case .superExpression = kind(of: object) { throw unexpectedToken() }
      property = try parsePrivateNameReference()
    } else {
      property = try parseIdentifierName()
    }
    let kind = JSNodeKind.memberExpression(
      object: object, property: property, isComputed: false, isOptional: isOptional)
    return makeNode(kind, from: start)
  }

  private mutating func parseComputedMember(
    of object: JSNodeID, from start: Int, isOptional: Bool
  ) throws(JSSyntaxError) -> JSNodeID {
    try advance()
    let property = try parseExpressionAllowingIn()
    try expect(.rightBracket)
    let kind = JSNodeKind.memberExpression(
      object: object, property: property, isComputed: true, isOptional: isOptional)
    return makeNode(kind, from: start)
  }

  /// Arguments: `(a, ...b)`.
  mutating func parseArguments() throws(JSSyntaxError) -> JSNodeList {
    try advance()
    let mark = scratch.count
    while !isPunctuator(.rightParenthesis) {
      scratch.append(try parseArgument(propagatesCover: false))
      guard try eat(.comma) else { break }
    }
    try expect(.rightParenthesis)
    return finishList(from: mark)
  }

  /// One argument: an AssignmentExpression or `...` and one.
  mutating func parseArgument(propagatesCover: Bool) throws(JSSyntaxError) -> JSNodeID {
    let outerContext = context
    context.remove(.disallowIn)
    defer { context = outerContext }
    let start = startOffset
    guard try eat(.ellipsis) else {
      return try parseAssignment(propagatesCover: propagatesCover)
    }
    let argument = try parseAssignment(propagatesCover: propagatesCover)
    return makeNode(.spreadElement(argument: argument), from: start)
  }
}
