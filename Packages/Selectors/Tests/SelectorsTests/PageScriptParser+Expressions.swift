extension PageScriptParser {
  /// The binary operators, loosest first, one precedence level each.
  private static let binaryLevels: [[String]] = [
    ["||"],
    ["&&"],
    ["==", "!=", "===", "!=="],
    ["<", ">", "<=", ">="],
    ["+", "-"],
  ]

  mutating func expression() -> PageScriptExpression {
    if let arrow = arrowFunction() {
      return arrow
    }
    if case .name(let name) = next, token(at: 1) == .punctuation("=") {
      position += 2
      return .assignment(name, expression())
    }
    let condition = binary(level: 0)
    guard consume("?") else { return condition }
    let then = expression()
    guard consume(":") else { return .unsupported("conditional") }
    return .conditional(condition, then, expression())
  }

  private mutating func binary(level: Int) -> PageScriptExpression {
    guard level < Self.binaryLevels.count else { return unary() }
    var left = binary(level: level + 1)
    while case .punctuation(let symbol) = next, Self.binaryLevels[level].contains(symbol) {
      position += 1
      left = .binary(symbol, left, binary(level: level + 1))
    }
    return left
  }

  private mutating func unary() -> PageScriptExpression {
    switch next {
    case .punctuation("!"), .punctuation("-"), .name("typeof"):
      guard case .punctuation(let symbol) = next else {
        position += 1
        return .unary("typeof", unary())
      }
      position += 1
      return .unary(symbol, unary())
    case .punctuation("++"):
      position += 1
      guard let name = name() else { return .unsupported("++") }
      return .increment(name, amount: 1)
    default:
      return postfix(primary())
    }
  }

  private mutating func postfix(_ operand: PageScriptExpression) -> PageScriptExpression {
    var expression = operand
    while true {
      if consume(".") {
        guard let name = name() else { return .unsupported("member") }
        expression = .member(expression, name)
      } else if consume("[") {
        let index = self.expression()
        guard consume("]") else { return .unsupported("index") }
        expression = .index(expression, index)
      } else if consume("(") {
        expression = .call(expression, list(closedBy: ")"))
      } else {
        return expression
      }
    }
  }

  /// Comma-separated expressions up to `closing`, which is consumed.
  private mutating func list(closedBy closing: String) -> [PageScriptExpression] {
    var expressions: [PageScriptExpression] = []
    while next != nil, !consume(closing) {
      expressions.append(expression())
      if !consume(","), next != .punctuation(closing) {
        return expressions + [.unsupported("list")]
      }
    }
    return expressions
  }

  private mutating func primary() -> PageScriptExpression {
    guard let token = next else { return .unsupported("end of script") }
    position += 1
    switch token {
    case .name("false"): return .literal(.boolean(false))
    case .name("function"):
      _ = name()
      guard let parameters = parameters(), consume("{") else { return .unsupported("function") }
      return .function(parameters: parameters, body: block())
    case .name("null"): return .literal(.null)
    case .name("true"): return .literal(.boolean(true))
    case .name("undefined"): return .literal(.undefined)
    case .name(let name): return .name(name)
    case .number(let number): return .literal(.number(number))
    case .string(let text): return .literal(.string(text))
    case .template(let parts): return .template(parts.map(Self.templatePart))
    case .punctuation("["): return .array(list(closedBy: "]"))
    case .punctuation("{"): return object()
    case .punctuation("("):
      let expression = self.expression()
      return consume(")") ? expression : .unsupported("parenthesis")
    case .punctuation(let symbol): return .unsupported(symbol)
    }
  }

  /// An object literal after its `{`: names or strings, each with a colon
  /// and a value, up to the `}`, which is consumed.
  private mutating func object() -> PageScriptExpression {
    var properties: [(name: String, value: PageScriptExpression)] = []
    while next != nil, !consume("}") {
      let key: String
      switch next {
      case .name(let name), .string(let name): key = name
      default: return .unsupported("object key")
      }
      position += 1
      guard consume(":") else { return .unsupported("object property") }
      properties.append((key, expression()))
      if !consume(","), next != .punctuation("}") {
        return .unsupported("object")
      }
    }
    return .object(properties)
  }

  private static func templatePart(_ part: TestScriptToken.TemplatePart) -> PageScriptTemplatePart {
    switch part {
    case .text(let text): .text(text)
    case .code(let code): .expression(expression(code))
    }
  }

  /// `name => body` or `(names) => body`, or `nil` when the next tokens are
  /// not an arrow function.
  private mutating func arrowFunction() -> PageScriptExpression? {
    let start = position
    let parameters: [String]?
    if case .name(let name) = next, token(at: 1) == .punctuation("=>") {
      position += 1
      parameters = [name]
    } else {
      parameters = self.parameters()
    }
    guard let parameters, consume("=>") else {
      position = start
      return nil
    }
    if consume("{") {
      return .function(parameters: parameters, body: block())
    }
    return .function(parameters: parameters, body: [.returnValue(expression())])
  }
}
