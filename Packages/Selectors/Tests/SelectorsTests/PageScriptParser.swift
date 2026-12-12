/// Parses the statements of a web-platform-tests page script into
/// ``PageScriptStatement``s. What it does not know parses as `unsupported`,
/// which fails when it runs.
struct PageScriptParser {
  let tokens: [TestScriptToken]
  var position = 0

  init(_ tokens: [TestScriptToken]) {
    self.tokens = tokens
  }

  /// Every statement of a script.
  static func statements(_ text: String) -> [PageScriptStatement] {
    var parser = Self(TestScriptTokenizer.tokens(text))
    var statements: [PageScriptStatement] = []
    while parser.next != nil {
      statements.append(parser.statement())
    }
    return statements
  }

  /// One expression, such as a template literal's substitution.
  static func expression(_ text: String) -> PageScriptExpression {
    var parser = Self(TestScriptTokenizer.tokens(text))
    let expression = parser.expression()
    return parser.next == nil ? expression : .unsupported("text after an expression")
  }

  var next: TestScriptToken? {
    position < tokens.count ? tokens[position] : nil
  }

  func token(at offset: Int) -> TestScriptToken? {
    position + offset < tokens.count ? tokens[position + offset] : nil
  }

  mutating func consume(_ punctuation: String) -> Bool {
    guard next == .punctuation(punctuation) else { return false }
    position += 1
    return true
  }

  mutating func consumeName(_ name: String) -> Bool {
    guard next == .name(name) else { return false }
    position += 1
    return true
  }

  mutating func name() -> String? {
    guard case .name(let name) = next else { return nil }
    position += 1
    return name
  }

  mutating func statement() -> PageScriptStatement {
    switch next {
    case .punctuation("{"):
      position += 1
      return .block(block())
    case .punctuation(";"):
      position += 1
      return .block([])
    case .name("const"), .name("let"), .name("var"):
      let declaration = self.declaration()
      _ = consume(";")
      return declaration
    case .name("for"): return forStatement()
    case .name("function"): return functionDeclaration()
    case .name("if"): return ifStatement()
    case .name("return"): return returnStatement()
    case .name("try"): return tryStatement()
    default:
      let expression = self.expression()
      _ = consume(";")
      return .expression(expression)
    }
  }

  /// Statements up to the closing `}`, which is consumed.
  mutating func block() -> [PageScriptStatement] {
    var statements: [PageScriptStatement] = []
    while next != nil, !consume("}") {
      statements.append(statement())
    }
    return statements
  }

  /// `{ statements }`, or nothing when there is no `{`.
  private mutating func braced() -> [PageScriptStatement]? {
    consume("{") ? block() : nil
  }

  private mutating func declaration() -> PageScriptStatement {
    position += 1
    guard let name = name() else { return skipStatement("declaration") }
    guard consume("=") else { return .declaration(name, nil) }
    return .declaration(name, expression())
  }

  private mutating func functionDeclaration() -> PageScriptStatement {
    position += 1
    guard let name = name(), let parameters = parameters(), let body = braced() else {
      return skipStatement("function")
    }
    return .function(name: name, parameters: parameters, body: body)
  }

  /// `(a, b)`: the names of a function's parameters.
  mutating func parameters() -> [String]? {
    guard consume("(") else { return nil }
    var names: [String] = []
    while !consume(")") {
      guard let name = name() else { return nil }
      names.append(name)
      _ = consume(",")
    }
    return names
  }

  private mutating func ifStatement() -> PageScriptStatement {
    position += 1
    guard consume("(") else { return skipStatement("if") }
    let condition = expression()
    guard consume(")") else { return skipStatement("if") }
    let then = statement()
    let otherwise = consumeName("else") ? statement() : nil
    return .ifElse(condition, then, otherwise)
  }

  private mutating func returnStatement() -> PageScriptStatement {
    position += 1
    if consume(";") || next == .punctuation("}") {
      return .returnValue(nil)
    }
    let value = expression()
    _ = consume(";")
    return .returnValue(value)
  }

  private mutating func tryStatement() -> PageScriptStatement {
    position += 1
    guard let body = braced(), consumeName("catch") else { return skipStatement("try") }
    var name: String?
    if consume("(") {
      name = self.name()
      guard consume(")") else { return skipStatement("catch") }
    }
    guard let handler = braced(), next != .name("finally") else { return skipStatement("catch") }
    return .tryCatch(body: body, name: name, handler: handler)
  }

  private mutating func forStatement() -> PageScriptStatement {
    position += 1
    guard consume("(") else { return skipStatement("for") }
    if case .name(let keyword) = next, ["const", "let", "var"].contains(keyword),
      case .name(let name) = token(at: 1), token(at: 2) == .name("of")
    {
      position += 3
      let sequence = expression()
      guard consume(")") else { return skipStatement("for") }
      return .forOf(name: name, sequence: sequence, body: statement())
    }
    var loop = PageScriptForLoop(body: .block([]))
    if !consume(";") {
      loop.initializer =
        [.name("const"), .name("let"), .name("var")].contains(next)
        ? declaration() : .expression(expression())
      guard consume(";") else { return skipStatement("for") }
    }
    if !consume(";") {
      loop.condition = expression()
      guard consume(";") else { return skipStatement("for") }
    }
    if !consume(")") {
      loop.update = expression()
      guard consume(")") else { return skipStatement("for") }
    }
    loop.body = statement()
    return .forLoop(loop)
  }

  /// Skips to the end of a statement this parser does not know.
  mutating func skipStatement(_ description: String) -> PageScriptStatement {
    var depth = 0
    while let token = next {
      if depth == 0, token == .punctuation("}") { break }
      position += 1
      depth += TestScript.depthChange(token)
      if depth <= 0, token == .punctuation(";") || token == .punctuation("}") { break }
    }
    return .unsupported(description)
  }
}
