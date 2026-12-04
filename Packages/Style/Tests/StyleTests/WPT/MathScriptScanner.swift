/// Finds the top-level helper calls and function declarations of a
/// web-platform-tests script, for `MathTestReader`. A helper is a function
/// whose name starts with `test_`.
enum MathScriptScanner {
  enum Item {
    case function(name: String, body: [MathTestReader.Call])
    case call(MathTestReader.Call)
  }

  static func topLevel(_ tokens: [TestScriptToken]) -> [Item] {
    var items: [Item] = []
    var depth = 0
    var index = 0
    while index < tokens.count {
      let token = tokens[index]
      if depth == 0, token == .name("function"), index + 1 < tokens.count,
        case .name(let name) = tokens[index + 1],
        let bodyStart = tokens[index...].firstIndex(of: .punctuation("{"))
      {
        let bodyEnd = closing(tokens, from: bodyStart)
        items.append(.function(name: name, body: calls(Array(tokens[bodyStart + 1..<bodyEnd]))))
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
    guard case .name(let name) = tokens[index], name.hasPrefix("test_"),
      index + 1 < tokens.count, tokens[index + 1] == .punctuation("(")
    else { return nil }
    let end = closing(tokens, from: index + 1)
    let arguments = split(Array(tokens[index + 2..<end])).map(argument)
    return (MathTestReader.Call(name: name, arguments: arguments), end)
  }

  /// The index of the bracket that closes the one at `start`.
  private static func closing(_ tokens: [TestScriptToken], from start: Int) -> Int {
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
  private static func split(_ tokens: [TestScriptToken]) -> [[TestScriptToken]] {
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
