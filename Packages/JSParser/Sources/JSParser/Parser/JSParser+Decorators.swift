import JSLexer

/// Decorators, from the decorators proposal (stage 3), which test262 tests. A DecoratorList may
/// come before a class and before a class element.
extension JSParser {
  /// DecoratorList: the expression after each `@`; empty if `token` is not `@`.
  mutating func parseDecorators() throws(JSSyntaxError) -> JSNodeList {
    guard isPunctuator(.atSign) else { return .empty }
    let mark = scratch.count
    while try eat(.atSign) {
      scratch.append(try parseDecorator())
    }
    return finishList(from: mark)
  }

  /// Decorator, after its `@`: `( Expression )`, or a DecoratorMemberExpression (an identifier
  /// and `.name` or `.#name` after it) with optional Arguments.
  private mutating func parseDecorator() throws(JSSyntaxError) -> JSNodeID {
    let start = startOffset
    if isPunctuator(.leftParenthesis) {
      try advance()
      let expression = try parseExpressionAllowingIn()
      try expect(.rightParenthesis)
      return makeNode(.parenthesizedExpression(expression: expression), from: start)
    }
    var expression = try parseIdentifierReference()
    while try eat(.dot) {
      expression = try parseMemberName(of: expression, from: start, isOptional: false)
    }
    guard isPunctuator(.leftParenthesis) else { return expression }
    let arguments = try parseArguments()
    let call = JSNodeKind.callExpression(
      callee: expression, arguments: arguments, isOptional: false)
    return makeNode(call, from: start)
  }
}
