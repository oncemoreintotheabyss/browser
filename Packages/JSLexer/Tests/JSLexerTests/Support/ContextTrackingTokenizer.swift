import JSLexer

/// Stands in for the parser in tests: tokenizes a whole source, guessing the goal symbol for each token
/// from the tokens before it.
///
/// Template nesting is tracked exactly. Whether a `/` is a division or starts a regular expression is a
/// heuristic: it is a division after something that looks like the end of an expression. The guesses
/// about what a `)` or `}` ends are approximations of what only a parser knows.
struct ContextTrackingTokenizer {
  private enum Brace {
    /// A block, function body, or class body: a statement can follow its `}`.
    case block
    /// An object literal or pattern: its `}` ends an expression.
    case expression
    /// The `${` of a template: its `}` resumes the template.
    case templateSubstitution
  }

  private var lexer: JSLexer
  private var braces: [Brace] = []
  /// For each open `(`, whether a statement or expression can start after its `)`, as in `if (a) /b/`.
  private var parentheses: [Bool] = []
  private var previous: JSTokenKind?
  /// Set after a `function` or `class` keyword that starts an expression: the number of open `(` at
  /// that point. The next `{` at that depth is the body, and its `}` ends the expression.
  private var expressionBodyDepth: Int?
  private var isRegularExpressionAllowed = true

  init(source: String, sourceType: JSSourceType) {
    lexer = JSLexer(source: source, sourceType: sourceType)
  }

  init(lexer: JSLexer) {
    self.lexer = lexer
  }

  mutating func nextToken() throws(JSLexicalError) -> JSToken {
    let token = try lexer.nextToken(goal: goal)
    update(after: token.kind)
    previous = token.kind
    return token
  }

  private var goal: JSLexicalGoal {
    if braces.last == .templateSubstitution {
      isRegularExpressionAllowed ? .inputElementRegExpOrTemplateTail : .inputElementTemplateTail
    } else {
      isRegularExpressionAllowed ? .inputElementRegExp : .inputElementDiv
    }
  }

  private mutating func update(after kind: JSTokenKind) {
    switch kind {
    case .endOfFile:
      break
    case .identifierName(let identifier):
      update(after: identifier)
    case .numericLiteral, .privateIdentifier, .regularExpressionLiteral, .stringLiteral:
      isRegularExpressionAllowed = false
    case .punctuator(let punctuator):
      update(after: punctuator)
    case .template(let element):
      update(after: element.position)
    }
  }

  private mutating func update(after identifier: JSIdentifierName) {
    let isDefinition = identifier.keyword == .function || identifier.keyword == .class
    if isDefinition && isRegularExpressionAllowed && isPreviousExpressionContext {
      expressionBodyDepth = parentheses.count
    }
    isRegularExpressionAllowed = Self.isOperator(identifier.keyword) && !isPreviousMemberAccess
  }

  /// Whether the `{` just scanned starts an object literal or the body of a function or class
  /// expression, rather than a block or a declaration body.
  private var isLeftBraceInExpression: Bool {
    if expressionBodyDepth == parentheses.count { return true }
    return isRegularExpressionAllowed && isPreviousExpressionContext
  }

  private mutating func update(after position: JSTemplateElement.Position) {
    if position == .middle || position == .tail {
      braces.removeLast()
    }
    if position.isFollowedBySubstitution {
      braces.append(.templateSubstitution)
    }
    isRegularExpressionAllowed = position.isFollowedBySubstitution
  }

  private mutating func update(after punctuator: JSPunctuator) {
    switch punctuator {
    case .decrement, .increment:
      break
    case .leftBrace:
      braces.append(isLeftBraceInExpression ? .expression : .block)
      expressionBodyDepth = nil
      isRegularExpressionAllowed = true
    case .leftParenthesis:
      parentheses.append(isPreviousStatementHeadKeyword)
      isRegularExpressionAllowed = true
    case .rightBrace:
      isRegularExpressionAllowed = braces.popLast() != .expression
    case .rightBracket:
      isRegularExpressionAllowed = false
    case .rightParenthesis:
      isRegularExpressionAllowed = parentheses.popLast() ?? false
    default:
      isRegularExpressionAllowed = true
    }
  }

  /// Keywords that are followed by an expression, so that a `/` after them starts a regular expression.
  private static func isOperator(_ keyword: JSKeyword?) -> Bool {
    switch keyword {
    case .await, .case, .delete, .do, .else, .extends, .in, .instanceof, .new, .return, .throw,
      .typeof, .void,
      .yield:
      true
    default:
      false
    }
  }

  /// Whether the previous token is `.` or `?.`, which makes any following word a property name.
  private var isPreviousMemberAccess: Bool {
    previous == .punctuator(.dot) || previous == .punctuator(.optionalChaining)
  }

  /// Whether the previous token is `if`, `for`, `while`, or `with`, whose `( ... )` is followed by a statement.
  private var isPreviousStatementHeadKeyword: Bool {
    guard case .identifierName(let identifier) = previous else { return false }
    switch identifier.keyword {
    case .for, .if, .while, .with: return true
    default: return false
    }
  }

  /// Whether a `{` after the previous token starts an object literal rather than a block.
  private var isPreviousExpressionContext: Bool {
    switch previous {
    case .identifierName(let identifier):
      Self.isOperator(identifier.keyword) && identifier.keyword != .do
        && identifier.keyword != .else
    case .punctuator(let punctuator):
      switch punctuator {
      case .arrow, .leftBrace, .rightBrace, .rightParenthesis, .semicolon: false
      default: true
      }
    default:
      false
    }
  }
}
