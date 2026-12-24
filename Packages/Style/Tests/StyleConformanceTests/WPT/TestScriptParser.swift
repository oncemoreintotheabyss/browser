/// The statements and expressions of the scripts in web-platform-tests'
/// CSS3 Selectors files: `test(function() { ... }, name)` around calls to
/// the assertion helpers of `common.js` and `testharness.js`, sometimes in
/// a counted `for` loop. Anything else parses as `unsupported`, and a case
/// that reaches it fails.
indirect enum TestScriptExpression {
  case call(TestScriptExpression, [TestScriptExpression])
  case function([TestScriptStatement])
  case member(TestScriptExpression, String)
  case name(String)
  case number(Double)
  case string(String)
  case template([TestScriptToken.TemplatePart])
  case unsupported(String)
}

enum TestScriptStatement {
  /// `const name = value;`, or `let` or `var`.
  case declaration(name: String, value: TestScriptExpression)
  case expression(TestScriptExpression)
  /// `for (let name = from; name <= through; ++name) { body }`.
  case loop(name: String, from: Int, through: Int, body: [TestScriptStatement])
  case unsupported(String)
}

struct TestScriptParser {
  private let tokens: [TestScriptToken]
  private var position = 0

  init(_ tokens: [TestScriptToken]) {
    self.tokens = tokens
  }

  /// Every statement of a script.
  static func statements(_ text: String) throws -> [TestScriptStatement] {
    var parser = Self(try TestScriptTokenizer.tokens(text))
    var statements: [TestScriptStatement] = []
    while parser.position < parser.tokens.count {
      statements.append(parser.statement())
    }
    return statements
  }

  private var next: TestScriptToken? {
    position < tokens.count ? tokens[position] : nil
  }

  private mutating func consume(_ punctuation: String) -> Bool {
    guard next == .punctuation(punctuation) else { return false }
    position += 1
    return true
  }

  private mutating func statement() -> TestScriptStatement {
    if next == .name("for") {
      position += 1
      return loop() ?? skipStatement("for")
    }
    if case .name(let keyword) = next, ["const", "let", "var"].contains(keyword),
      position + 2 < tokens.count, case .name(let name) = tokens[position + 1],
      tokens[position + 2] == .punctuation("=")
    {
      position += 3
      let value = expression()
      _ = consume(";")
      return .declaration(name: name, value: value)
    }
    if case .name(let keyword) = next, ["await", "const", "let", "var"].contains(keyword) {
      return skipStatement(keyword)
    }
    let expression = self.expression()
    _ = consume(";")
    return .expression(expression)
  }

  /// `( let i = A ; i <= B ; ++i ) { ... }`, or `<` for an exclusive end.
  private mutating func loop() -> TestScriptStatement? {
    guard consume("("), next == .name("let"), position + 3 < tokens.count,
      case .name(let name) = tokens[position + 1], tokens[position + 2] == .punctuation("="),
      case .number(let from) = tokens[position + 3]
    else { return nil }
    position += 4
    guard consume(";"), next == .name(name) else { return nil }
    position += 1
    let isInclusive = consume("<=")
    guard isInclusive || consume("<"), case .number(let end) = next else { return nil }
    position += 1
    guard consume(";"), consume("++"), next == .name(name) else { return nil }
    position += 1
    guard consume(")"), consume("{") else { return nil }
    let body = block()
    return .loop(name: name, from: Int(from), through: Int(end) - (isInclusive ? 0 : 1), body: body)
  }

  /// Statements up to the closing `}`, which is consumed.
  private mutating func block() -> [TestScriptStatement] {
    var statements: [TestScriptStatement] = []
    while position < tokens.count, !consume("}") {
      statements.append(statement())
    }
    return statements
  }

  /// Skips to the end of a statement this parser does not know.
  private mutating func skipStatement(_ description: String) -> TestScriptStatement {
    var depth = 0
    while let token = next {
      position += 1
      switch token {
      case .punctuation("("), .punctuation("{"), .punctuation("["): depth += 1
      case .punctuation(")"), .punctuation("}"), .punctuation("]"): depth -= 1
      case .punctuation(";") where depth <= 0: return .unsupported(description)
      default: break
      }
      if depth < 0 { break }
    }
    return .unsupported(description)
  }

  private mutating func expression() -> TestScriptExpression {
    var expression = primary()
    while true {
      if consume(".") {
        guard case .name(let name) = next else { return .unsupported("member") }
        position += 1
        expression = .member(expression, name)
      } else if consume("(") {
        var arguments: [TestScriptExpression] = []
        while position < tokens.count, !consume(")") {
          arguments.append(self.expression())
          _ = consume(",")
        }
        expression = .call(expression, arguments)
      } else {
        return expression
      }
    }
  }

  private mutating func primary() -> TestScriptExpression {
    guard let token = next else { return .unsupported("end") }
    position += 1
    switch token {
    case .name("function"):
      guard consume("("), consume(")"), consume("{") else { return .unsupported("function") }
      return .function(block())
    case .name(let name): return .name(name)
    case .number(let number): return .number(number)
    case .string(let string): return .string(string)
    case .template(let parts): return .template(parts)
    case .punctuation(let punctuation): return .unsupported(punctuation)
    }
  }
}
