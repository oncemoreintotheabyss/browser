/// Finds the top-level helper calls and function declarations of a
/// web-platform-tests script, for `MathTestReader`. A helper is a function
/// whose name starts with `test_`, or `computed-testcommon.js`'s
/// `testComputedValueGreaterOrLowerThan`.
enum MathScriptScanner {
  enum Item {
    /// A function declaration: its parameters' names (empty for a destructured one) and the
    /// helper calls in its body.
    case function(name: String, parameters: [String], body: [MathTestReader.Call])
    case call(MathTestReader.Call)
  }

  static func topLevel(_ tokens: [TestScriptToken]) -> [Item] {
    var items: [Item] = []
    var depth = 0
    var index = 0
    while index < tokens.count {
      let token = tokens[index]
      // The body starts after the parameter list, which may hold a `{` of its own
      // (`{prop}={}`).
      if depth == 0, token == .name("function"), index + 2 < tokens.count,
        case .name(let name) = tokens[index + 1], tokens[index + 2] == .punctuation("("),
        let bodyStart = tokens[closing(tokens, from: index + 2)...].firstIndex(
          of: .punctuation("{"))
      {
        let bodyEnd = closing(tokens, from: bodyStart)
        let body = calls(Array(tokens[bodyStart + 1..<bodyEnd]))
        let parameters = parameterNames(Array(tokens[(index + 2)..<bodyStart]))
        items.append(.function(name: name, parameters: parameters, body: body))
        index = bodyEnd + 1
        continue
      }
      if depth == 0, let (call, end) = helperCall(tokens, at: index) {
        items.append(.call(call))
        index = end + 1
        continue
      }
      depth += change(token)
      index += 1
    }
    return items
  }

  /// The tokens with each `for (let name of [literals]) { body }` replaced
  /// by its body once per literal, the literal written in place of `name`
  /// and of `${name}` in templates, so the calls inside read as top-level
  /// calls with literal arguments. Loops inside loops are expanded too.
  static func expandingLoops(_ tokens: [TestScriptToken]) -> [TestScriptToken] {
    var result: [TestScriptToken] = []
    var index = 0
    while index < tokens.count {
      guard let loop = literalLoop(tokens, at: index) else {
        result.append(tokens[index])
        index += 1
        continue
      }
      for literal in loop.literals {
        let body = loop.body.map { substituting(loop.name, with: literal, in: $0) }
        result += expandingLoops(body)
      }
      index = loop.end + 1
    }
    return result
  }

  /// The tokens with each name of a top-level `const name = 'text';`
  /// replaced by its string after the declaration, in templates too.
  static func inliningConstants(_ tokens: [TestScriptToken]) -> [TestScriptToken] {
    var constants: [String: String] = [:]
    var result: [TestScriptToken] = []
    var index = 0
    while index < tokens.count {
      if tokens[index] == .name("const"), index + 3 < tokens.count,
        case .name(let name) = tokens[index + 1], tokens[index + 2] == .punctuation("="),
        case .string(let text) = tokens[index + 3]
      {
        constants[name] = text
        result += tokens[index...(index + 3)]
        index += 4
        continue
      }
      var token = tokens[index]
      for (name, text) in constants {
        token = substituting(name, with: text, in: token)
      }
      result.append(token)
      index += 1
    }
    return result
  }

  private struct LiteralLoop {
    var name: String
    var literals: [String]
    var body: [TestScriptToken]
    var end: Int
  }

  /// `for (let name of [literals]) { body }` starting at `index`, where each
  /// literal is a string or a number.
  private static func literalLoop(_ tokens: [TestScriptToken], at index: Int) -> LiteralLoop? {
    guard tokens[index] == .name("for"), index + 6 < tokens.count,
      tokens[index + 1] == .punctuation("("), case .name(let name) = tokens[index + 3],
      tokens[index + 4] == .name("of"), tokens[index + 5] == .punctuation("[")
    else { return nil }
    let listEnd = closing(tokens, from: index + 5)
    guard listEnd + 2 < tokens.count, tokens[listEnd + 1] == .punctuation(")"),
      tokens[listEnd + 2] == .punctuation("{")
    else { return nil }
    var literals: [String] = []
    for element in split(Array(tokens[index + 6..<listEnd])) {
      guard let literal = literal(element) else { return nil }
      literals.append(literal)
    }
    let end = closing(tokens, from: listEnd + 2)
    return LiteralLoop(
      name: name, literals: literals, body: Array(tokens[listEnd + 3..<end]), end: end)
  }

  /// A string or a number, possibly negative, as text.
  private static func literal(_ tokens: [TestScriptToken]) -> String? {
    if tokens.count == 1, case .string(let text) = tokens[0] { return text }
    if tokens.count == 1, case .number(let value) = tokens[0] { return number(value) }
    if tokens.count == 2, tokens[0] == .punctuation("-"), case .number(let value) = tokens[1] {
      return number(-value)
    }
    return nil
  }

  /// A number as JavaScript writes it in a template.
  private static func number(_ value: Double) -> String {
    value == value.rounded() && abs(value) < 1e15 ? String(Int(value)) : String(value)
  }

  private static func substituting(
    _ name: String, with literal: String, in token: TestScriptToken
  ) -> TestScriptToken {
    switch token {
    case .name(name): return .string(literal)
    case .template(let parts):
      return .template(
        parts.map { part in part == .name(name) ? .text(literal) : part })
    default: return token
    }
  }

  /// The names of a function's parameters, from the tokens between its name and its body:
  /// each parameter's leading name, or an empty name for a destructured one.
  private static func parameterNames(_ tokens: [TestScriptToken]) -> [String] {
    guard tokens.first == .punctuation("(") else { return [] }
    let end = closing(tokens, from: 0)
    return split(Array(tokens[1..<end])).map { parameter in
      if case .name(let name)? = parameter.first { name } else { "" }
    }
  }

  /// Every helper call in `tokens`, at any depth.
  private static func calls(_ tokens: [TestScriptToken]) -> [MathTestReader.Call] {
    var result: [MathTestReader.Call] = []
    var index = 0
    while index < tokens.count {
      if let (call, end) = helperCall(tokens, at: index) {
        result.append(call)
        index = end + 1
      } else {
        index += 1
      }
    }
    return result
  }

  /// The helper call starting at `index`, and the index of its `)`.
  private static func helperCall(_ tokens: [TestScriptToken], at index: Int)
    -> (MathTestReader.Call, Int)?
  {
    guard case .name(let name) = tokens[index],
      name.hasPrefix("test_") || name == "testComputedValueGreaterOrLowerThan",
      index + 1 < tokens.count, tokens[index + 1] == .punctuation("(")
    else { return nil }
    let end = closing(tokens, from: index + 1)
    let arguments = split(Array(tokens[index + 2..<end])).map(argument)
    return (MathTestReader.Call(name: name, arguments: arguments), end)
  }

  /// The index of the bracket that closes the one at `start`.
  static func closing(_ tokens: [TestScriptToken], from start: Int) -> Int {
    var depth = 0
    for index in start..<tokens.count {
      depth += change(tokens[index])
      if depth == 0 { return index }
    }
    return tokens.count - 1
  }

  private static func change(_ token: TestScriptToken) -> Int {
    switch token {
    case .punctuation("("), .punctuation("{"), .punctuation("["): 1
    case .punctuation(")"), .punctuation("}"), .punctuation("]"): -1
    default: 0
    }
  }

  /// Arguments split at top-level commas.
  static func split(_ tokens: [TestScriptToken]) -> [[TestScriptToken]] {
    var arguments: [[TestScriptToken]] = []
    var current: [TestScriptToken] = []
    var depth = 0
    for token in tokens {
      if depth == 0, token == .punctuation(",") {
        arguments.append(current)
        current = []
        continue
      }
      depth += change(token)
      current.append(token)
    }
    if !current.isEmpty { arguments.append(current) }
    return arguments
  }

  private static func argument(_ tokens: [TestScriptToken]) -> MathTestReader.Argument {
    if tokens.count == 1, case .string(let text) = tokens[0] { return .string(text) }
    if tokens.count == 1, case .template(let parts) = tokens[0] {
      var text = ""
      var isLiteral = true
      for part in parts {
        switch part {
        case .text(let piece): text += piece
        case .name(let name):
          text += "${\(name)}"
          isLiteral = false
        }
      }
      return isLiteral ? .string(text) : .other(text)
    }
    if tokens.first == .punctuation("{") { return .options(options(tokens)) }
    if tokens.count == 1, case .name(let name) = tokens[0] { return .other(name) }
    if tokens.count == 3, case .name(let name) = tokens[0], tokens[1] == .punctuation("||"),
      case .string(let fallback) = tokens[2]
    {
      return .orDefault(name: name, fallback: fallback)
    }
    return .other("expression")
  }

  /// `{ key: value, ... }` with string, number, or name values.
  private static func options(_ tokens: [TestScriptToken]) -> [String: String] {
    var result: [String: String] = [:]
    var index = 1
    while index + 2 < tokens.count {
      let key: String
      switch tokens[index] {
      case .name(let name), .string(let name): key = name
      default:
        index += 1
        continue
      }
      guard tokens[index + 1] == .punctuation(":") else {
        index += 1
        continue
      }
      switch tokens[index + 2] {
      case .string(let value), .name(let value): result[key] = value
      case .number(let value): result[key] = String(value)
      default: break
      }
      index += 3
    }
    return result
  }
}
