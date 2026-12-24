/// Reads the cases of web-platform-tests' `css/css-color/parsing` files:
/// calls of the helpers of `parsing-testcommon.js`,
/// `computed-testcommon.js`, and `color-testcommon.js`, run through the
/// small part of JavaScript those files use around them: arrays of strings
/// assigned to a name, `for (const name of array) { ... }` loops (nested
/// too), template literals, and `name[index]`. A call with an argument
/// this reader cannot evaluate is not read.
struct ColorTestReader {
  indirect enum Value {
    case string(String)
    case list([Value])
  }

  enum Check: Equatable {
    /// The value, set on the property, computes to the same color as the
    /// expected one (or is valid, when there is none).
    case computed(property: String, value: String, expected: String?)
    /// The same, with `#target`'s `color` set to `currentColor` first, for
    /// the files' `fuzzy_test_computed_color_using_currentcolor` and
    /// `test_currentcolor_alpha`.
    case computedOver(currentColor: String, property: String, value: String, expected: String)
    /// The value parses, to the same color as the expected one if given.
    case valid(property: String, value: String, expected: String?)
    case invalid(property: String, value: String)
  }

  struct TestCase {
    var name: String
    var check: Check
  }

  private let tokens: [TestScriptToken]
  private var variables: [String: Value] = [:]
  private var cases: [TestCase] = []

  private init(tokens: [TestScriptToken]) {
    self.tokens = tokens
  }

  static func cases(in script: String) throws -> [TestCase] {
    var reader = Self(tokens: try TestScriptTokenizer.tokens(script))
    reader.run(0..<reader.tokens.count, bindings: [:])
    return reader.cases
  }

  private mutating func run(_ range: Range<Int>, bindings: [String: Value]) {
    var index = range.lowerBound
    while index < range.upperBound {
      if let end = loop(at: index, bindings) ?? assignment(at: index, bindings)
        ?? call(at: index, bindings)
      {
        index = end + 1
      } else {
        index += 1
      }
    }
  }

  /// `for (const name of expression) { body }`, run once per element.
  private mutating func loop(at index: Int, _ bindings: [String: Value]) -> Int? {
    guard tokens[index] == .name("for"), index + 5 < tokens.count,
      tokens[index + 1] == .punctuation("("), case .name(let name) = tokens[index + 3],
      tokens[index + 4] == .name("of")
    else { return nil }
    let close = MathScriptScanner.closing(tokens, from: index + 1)
    guard close + 1 < tokens.count, tokens[close + 1] == .punctuation("{") else { return nil }
    let end = MathScriptScanner.closing(tokens, from: close + 1)
    guard case .list(let elements)? = evaluate(Array(tokens[index + 5..<close]), bindings) else {
      return end
    }
    for element in elements {
      var inner = bindings
      inner[name] = element
      run(close + 2..<end, bindings: inner)
    }
    return end
  }

  /// `name = [ ... ]`, with or without `const`, `let`, or `var`.
  private mutating func assignment(at index: Int, _ bindings: [String: Value]) -> Int? {
    guard case .name(let name) = tokens[index], index + 2 < tokens.count,
      tokens[index + 1] == .punctuation("="), tokens[index + 2] == .punctuation("[")
    else { return nil }
    let end = MathScriptScanner.closing(tokens, from: index + 2)
    variables[name] = evaluate(Array(tokens[index + 2...end]), bindings)
    return end
  }

  private mutating func call(at index: Int, _ bindings: [String: Value]) -> Int? {
    guard case .name(let helper) = tokens[index], Self.helpers.contains(helper),
      index + 1 < tokens.count, tokens[index + 1] == .punctuation("(")
    else { return nil }
    let end = MathScriptScanner.closing(tokens, from: index + 1)
    let arguments = MathScriptScanner.split(Array(tokens[index + 2..<end]))
    let strings = arguments.map { argument -> String? in
      if case .string(let text)? = evaluate(argument, bindings) { text } else { nil }
    }
    if let testCase = Self.testCase(helper, strings) { cases.append(testCase) }
    return end
  }

  private static let helpers: Set<String> = [
    "fuzzy_test_computed_color", "fuzzy_test_computed_color_property",
    "fuzzy_test_computed_color_using_currentcolor", "fuzzy_test_valid_color",
    "test_computed_value", "test_currentcolor_alpha", "test_invalid_value", "test_valid_value",
  ]

  /// The case a helper call checks, from its arguments as strings (nil for
  /// one that is not a string).
  private static func testCase(_ helper: String, _ arguments: [String?]) -> TestCase? {
    func argument(_ index: Int) -> String? {
      index < arguments.count ? arguments[index] : nil
    }
    let check: Check
    switch helper {
    case "fuzzy_test_computed_color":
      guard let value = argument(0) else { return nil }
      check = .computed(property: "color", value: value, expected: argument(1))
    case "fuzzy_test_computed_color_using_currentcolor", "test_currentcolor_alpha":
      // Both set `#target`'s color, to the expected color when none is
      // given, and check `background-color`.
      guard let value = argument(0), let expected = argument(1) else { return nil }
      check = .computedOver(
        currentColor: argument(2) ?? expected, property: "background-color", value: value,
        expected: expected)
    case "fuzzy_test_valid_color":
      guard let value = argument(0) else { return nil }
      check = .valid(property: "color", value: value, expected: argument(1))
    case "test_computed_value", "fuzzy_test_computed_color_property":
      guard let property = argument(0), let value = argument(1) else { return nil }
      check = .computed(property: property, value: value, expected: argument(2))
    case "test_valid_value":
      guard let property = argument(0), let value = argument(1) else { return nil }
      check = .valid(property: property, value: value, expected: argument(2))
    default:
      guard let property = argument(0), let value = argument(1) else { return nil }
      check = .invalid(property: property, value: value)
    }
    return TestCase(name: name(of: check), check: check)
  }

  private static func name(of check: Check) -> String {
    switch check {
    case .computed(let property, let value, let expected):
      "\(property): \(value) computes to \(expected ?? value)"
    case .computedOver(let currentColor, let property, let value, let expected):
      "\(property): \(value) computes to \(expected) with color: \(currentColor)"
    case .valid(let property, let value, let expected):
      "\(property): \(value) is valid as \(expected ?? value)"
    case .invalid(let property, let value):
      "\(property): \(value) is invalid"
    }
  }

  /// A string, a template with bound names, a bound name, `name[index]`,
  /// or an array of those.
  private func evaluate(_ expression: [TestScriptToken], _ bindings: [String: Value]) -> Value? {
    switch expression.first {
    case .string(let text)? where expression.count == 1:
      return .string(text)
    case .template(let parts)? where expression.count == 1:
      var text = ""
      for part in parts {
        switch part {
        case .text(let piece): text += piece
        case .name(let name):
          guard case .string(let value)? = bindings[name] else { return nil }
          text += value
        }
      }
      return .string(text)
    case .name(let name)?:
      let value = bindings[name] ?? variables[name]
      if expression.count == 1 { return value }
      guard expression.count == 4, expression[1] == .punctuation("["),
        case .number(let number) = expression[2], case .list(let elements)? = value,
        Int(number) < elements.count
      else { return nil }
      return elements[Int(number)]
    case .punctuation("[")? where expression.last == .punctuation("]"):
      let inner = Array(expression.dropFirst().dropLast())
      return .list(
        MathScriptScanner.split(inner).filter { !$0.isEmpty }.compactMap { evaluate($0, bindings) })
    default:
      return nil
    }
  }
}
