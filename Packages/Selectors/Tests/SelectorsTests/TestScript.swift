/// The helper calls of a web-platform-tests script, read without running
/// it: the calls at its top level, and the calls inside the functions those
/// call, with the functions' parameters bound to the arguments.
///
/// A call to a helper (a name in `helpers`) is kept as it is, with its
/// arguments evaluated, and the body of a function of that name is not
/// looked into: the test does in Swift what the helper does. A call to a
/// function the script declares is replaced by the calls in its body. Calls
/// to anything else are ignored, so a test that reads a script this way
/// should check that it found every subtest.
struct TestScript {
  /// A call with its arguments; an argument that could not be evaluated is
  /// `nil`.
  struct Call: Equatable {
    var name: String
    var arguments: [TestScriptValue?]
  }

  /// A call as it is written.
  private struct Written {
    var name: String
    var arguments: [TestScriptExpression]
  }

  private struct Function {
    var name: String
    var parameters: [String]
    var body: [Written]
  }

  private var functions: [String: Function] = [:]
  private var calls: [Written] = []

  /// Reads the declarations and calls at the top level of `text`.
  init(_ text: String) {
    let tokens = TestScriptTokenizer.tokens(text)[...]
    var depth = 0
    var index = 0
    while index < tokens.count {
      if depth == 0, let (function, end) = Self.function(tokens, at: index) {
        functions[function.name] = function
        index = end + 1
      } else if depth == 0, let (call, end) = Self.call(tokens, at: index) {
        calls.append(call)
        index = end + 1
      } else {
        depth += Self.depthChange(tokens[index])
        index += 1
      }
    }
  }

  /// The helper calls the script makes, in order.
  func helperCalls(_ helpers: Set<String>) -> [Call] {
    calls.flatMap { expand($0, bindings: [:], helpers: helpers, depth: 0) }
  }

  private func expand(
    _ call: Written,
    bindings: [String: TestScriptValue],
    helpers: Set<String>,
    depth: Int
  ) -> [Call] {
    let arguments = call.arguments.map { $0.value(bindings) }
    if helpers.contains(call.name) {
      return [Call(name: call.name, arguments: arguments)]
    }
    guard let function = functions[call.name], depth < 10 else { return [] }
    var inner: [String: TestScriptValue] = [:]
    for (parameter, argument) in zip(function.parameters, arguments) {
      inner[parameter] = argument
    }
    return function.body.flatMap { expand($0, bindings: inner, helpers: helpers, depth: depth + 1) }
  }

  /// `function name(parameters) { body }` at `index`, and the index of its
  /// closing brace.
  private static func function(_ tokens: ArraySlice<TestScriptToken>, at index: Int)
    -> (Function, Int)?
  {
    guard tokens[index] == .name("function"), index + 2 < tokens.endIndex,
      case .name(let name) = tokens[index + 1], tokens[index + 2] == .punctuation("(")
    else { return nil }
    let parametersEnd = closing(tokens, from: index + 2)
    let parameters = tokens[index + 3..<parametersEnd].compactMap { token in
      if case .name(let parameter) = token { parameter } else { nil }
    }
    guard parametersEnd + 1 < tokens.endIndex, tokens[parametersEnd + 1] == .punctuation("{") else {
      return nil
    }
    let bodyEnd = closing(tokens, from: parametersEnd + 1)
    let body = calls(in: tokens[parametersEnd + 2..<bodyEnd])
    return (Function(name: name, parameters: parameters, body: body), bodyEnd)
  }

  /// Every call in `tokens`, at any depth, that is not a method call or
  /// inside another call.
  private static func calls(in tokens: ArraySlice<TestScriptToken>) -> [Written] {
    var result: [Written] = []
    var index = tokens.startIndex
    while index < tokens.endIndex {
      let isMethod = index > tokens.startIndex && tokens[index - 1] == .punctuation(".")
      if !isMethod, let (call, end) = call(tokens, at: index) {
        result.append(call)
        index = end + 1
      } else {
        index += 1
      }
    }
    return result
  }

  /// `name(arguments)` at `index`, and the index of its `)`.
  private static func call(_ tokens: ArraySlice<TestScriptToken>, at index: Int) -> (Written, Int)?
  {
    guard case .name(let name) = tokens[index], name != "function",
      index + 1 < tokens.endIndex, tokens[index + 1] == .punctuation("(")
    else { return nil }
    let end = closing(tokens, from: index + 1)
    let arguments = TestScriptExpression.split(tokens[index + 2..<end], at: ",")
    return (Written(name: name, arguments: arguments.map(TestScriptExpression.init)), end)
  }

  /// The index of the bracket that closes the one at `start`, or the end
  /// of `tokens` when none does.
  private static func closing(_ tokens: ArraySlice<TestScriptToken>, from start: Int) -> Int {
    var depth = 0
    for index in start..<tokens.endIndex {
      depth += depthChange(tokens[index])
      if depth == 0 { return index }
    }
    return tokens.endIndex
  }

  static func depthChange(_ token: TestScriptToken) -> Int {
    switch token {
    case .punctuation("("), .punctuation("{"), .punctuation("["): 1
    case .punctuation(")"), .punctuation("}"), .punctuation("]"): -1
    default: 0
    }
  }
}
