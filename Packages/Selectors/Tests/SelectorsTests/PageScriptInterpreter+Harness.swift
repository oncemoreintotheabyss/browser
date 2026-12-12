extension PageScriptInterpreter {
  /// The global functions: testharness.js's `test` and assertions,
  /// `css/support/parsing-testcommon.js`'s `test_invalid_selector`, and the
  /// few of JavaScript's own that the pages call.
  private static let globalFunctions: Set<String> = [
    "assert_array_equals",
    "assert_equals",
    "assert_false",
    "assert_in_array",
    "assert_not_equals",
    "assert_throws_dom",
    "assert_true",
    "assert_unreached",
    "parseInt",
    "test",
    "test_invalid_selector",
  ]

  /// Functions a page's own scripts may not replace: the helpers of
  /// `parsing-testcommon.js` are done here, since what they call
  /// (`insertRule`, `CSS.supports`) is not.
  static let protectedNames: Set<String> = ["test_invalid_selector"]

  func globalValue(_ name: String) -> PageScriptValue? {
    if Self.globalFunctions.contains(name) {
      return .function(.builtIn(name, receiver: nil))
    }
    switch name {
    case "Array":
      return .object([
        "from": .function(.builtIn("Array.from", receiver: nil)),
        "isArray": .function(.builtIn("Array.isArray", receiver: nil)),
      ])
    case "document": return .node(page.document)
    default: return nil
    }
  }

  func callGlobal(_ name: String, _ arguments: [PageScriptValue]) throws -> PageScriptValue {
    let first = arguments.first ?? .undefined
    let second = arguments.count > 1 ? arguments[1] : .undefined
    switch name {
    case "Array.from":
      guard case .array(let elements) = first else { return .array([]) }
      guard case .function = second else { return first }
      return .array(try elements.map { try call(second, [$0]) })
    case "Array.isArray":
      if case .array = first { return .boolean(true) }
      return .boolean(false)
    case "parseInt":
      return .number(
        Double(first.text.trimmingPrefix(while: \.isWhitespace).prefix(while: \.isNumber)) ?? .nan)
    case "test":
      var testName = second.text
      if case .undefined = second { testName = page.title }
      record(testName) { _ = try call(first, []) }
    case "test_invalid_selector":
      let testName = SelectorParsingCase.quote(first.text) + " should be an invalid selector"
      record(testName) {
        if page.selectors(first.text) != nil { throw PageScriptError.assertion("parsed") }
      }
    default:
      try assert(name, arguments)
    }
    return .undefined
  }

  /// Runs a subtest and records how it went.
  private func record(_ name: String, _ body: () throws -> Void) {
    do {
      try body()
      results.append((name, nil))
    } catch {
      results.append((name, "\(error)"))
    }
  }

  private func assert(_ name: String, _ arguments: [PageScriptValue]) throws {
    let first = arguments.first ?? .undefined
    let second = arguments.count > 1 ? arguments[1] : .undefined
    let holds: Bool
    switch name {
    case "assert_array_equals":
      guard case .array(let actual) = first, case .array(let expected) = second else {
        throw PageScriptError.assertion("\(name): not arrays")
      }
      holds =
        actual.count == expected.count
        && zip(actual, expected).allSatisfy { $0.isStrictlyEqual(to: $1) }
    case "assert_equals": holds = first.isStrictlyEqual(to: second)
    case "assert_false": holds = first.isStrictlyEqual(to: .boolean(false))
    case "assert_in_array":
      guard case .array(let elements) = second else { throw PageScriptError.assertion(name) }
      holds = elements.contains { $0.isStrictlyEqual(to: first) }
    case "assert_not_equals": holds = !first.isStrictlyEqual(to: second)
    case "assert_throws_dom": holds = try throwsDOMException(first.text, calling: second)
    case "assert_true": holds = first.isStrictlyEqual(to: .boolean(true))
    default: holds = false
    }
    guard holds else {
      throw PageScriptError.assertion("\(name)(\(arguments.map(\.text).joined(separator: ", ")))")
    }
  }

  /// Whether calling `function` throws the DOM exception `type`, written
  /// as a legacy code name (`SYNTAX_ERR`) or a name (`SyntaxError`).
  private func throwsDOMException(_ type: String, calling function: PageScriptValue) throws -> Bool
  {
    let names = ["SYNTAX_ERR": "SyntaxError"]
    do {
      _ = try call(function, [])
    } catch PageScriptError.thrown(.object(let members)) {
      return members["name"]?.text == (names[type] ?? type)
    } catch PageScriptError.thrown {
      return false
    }
    return false
  }
}
