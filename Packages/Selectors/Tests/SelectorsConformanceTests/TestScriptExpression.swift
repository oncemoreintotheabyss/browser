/// What an argument of a helper call evaluates to.
enum TestScriptValue: Equatable {
  case array([TestScriptValue])
  case boolean(Bool)
  case null
  case number(Double)
  case string(String)

  /// The text, when this is a string.
  var text: String? {
    if case .string(let text) = self { text } else { nil }
  }
}

/// An argument of a helper call, in the forms web-platform-tests'
/// `css/selectors` scripts pass: literals, array literals, names, and
/// strings joined with `+`. Anything else is `unsupported`.
indirect enum TestScriptExpression: Equatable {
  case array([TestScriptExpression])
  case concatenation([TestScriptExpression])
  case name(String)
  case number(Double)
  case string(String)
  case unsupported

  /// Reads one argument: the tokens between two commas.
  init(_ tokens: ArraySlice<TestScriptToken>) {
    let terms = TestScriptExpression.split(tokens, at: "+")
    guard terms.count == 1 else {
      self = .concatenation(terms.map(TestScriptExpression.init))
      return
    }
    switch (tokens.first, tokens.count) {
    case (.name(let name)?, 1): self = .name(name)
    case (.number(let number)?, 1): self = .number(number)
    case (.string(let text)?, 1): self = .string(text)
    case (.punctuation("[")?, _) where tokens.last == .punctuation("]"):
      let elements = TestScriptExpression.split(tokens.dropFirst().dropLast(), at: ",")
      self = .array(elements.map(TestScriptExpression.init))
    default: self = .unsupported
    }
  }

  /// The value, with `bindings` for the names of a function's parameters,
  /// or `nil` when it cannot be evaluated.
  func value(_ bindings: [String: TestScriptValue]) -> TestScriptValue? {
    switch self {
    case .array(let elements):
      let values = elements.compactMap { $0.value(bindings) }
      return values.count == elements.count ? .array(values) : nil
    case .concatenation(let terms):
      let texts = terms.compactMap { $0.value(bindings)?.text }
      return texts.count == terms.count ? .string(texts.joined()) : nil
    case .name("false"): return .boolean(false)
    case .name("null"): return .null
    case .name("true"): return .boolean(true)
    case .name(let name): return bindings[name]
    case .number(let number): return .number(number)
    case .string(let text): return .string(text)
    case .unsupported: return nil
    }
  }

  /// Splits `tokens` at each `separator` outside brackets. Empty pieces
  /// are dropped, which is what a trailing comma needs.
  static func split(_ tokens: ArraySlice<TestScriptToken>, at separator: String)
    -> [ArraySlice<TestScriptToken>]
  {
    var pieces: [ArraySlice<TestScriptToken>] = []
    var depth = 0
    var start = tokens.startIndex
    for index in tokens.indices {
      depth += TestScript.depthChange(tokens[index])
      if depth == 0, tokens[index] == .punctuation(separator) {
        pieces.append(tokens[start..<index])
        start = index + 1
      }
    }
    pieces.append(tokens[start..<tokens.endIndex])
    return pieces.filter { !$0.isEmpty }
  }
}
