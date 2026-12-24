/// Reads the cases of web-platform-tests' math function files in
/// `css/css-values`: the top-level calls of their scripts whose arguments
/// are literals, through the helpers of `css/support/numeric-testcommon.js`
/// and `parsing-testcommon.js` (`test_math_used`, `test_invalid_value`,
/// `test_plus_infinity`, ...) and the file's own one-line wrappers around
/// them (`function test_invalid_angle(value) { test_invalid_value(...) }`).
///
/// A call whose arguments are not all literals (inside a loop, or with a
/// `${name}` in a template) is not read, and neither is a helper this
/// reader does not know.
struct MathTestReader {
  /// The type a value is tested as, and how it is checked through a
  /// property `Style` has.
  enum ValueType: String {
    case angle, flex, frequency, integer, length, number, resolution, time
  }

  /// What a case checks.
  enum Check: Equatable {
    /// The value and the expected value resolve to the same thing.
    case equivalent(value: String, expected: String, type: ValueType, approximately: Double?)
    /// The value is invalid in `property` (with `$` standing for the
    /// value), or as `type`.
    case invalid(value: String, property: String)
    case invalidAs(value: String, type: ValueType)
    /// The value resolves to at least a million, or at most minus a
    /// million: `testComputedValueGreaterOrLowerThan` with the file's
    /// `REALLY_LARGE` or `REALLY_LARGE_NEGATIVE`.
    case beyond(value: String, type: ValueType, isPositive: Bool)
  }

  struct TestCase {
    var name: String
    var check: Check
  }

  /// A helper call as written: its name and its literal arguments.
  struct Call {
    var name: String
    var arguments: [Argument]
  }

  enum Argument {
    case string(String)
    case options([String: String])
    /// A template literal with `${...}` in it, or any other expression.
    case other(String)
    /// `name || 'fallback'`: a parameter, or a string when it is not given.
    case orDefault(name: String, fallback: String)

    var string: String? {
      if case .string(let text) = self { text } else { nil }
    }
  }

  /// The wrappers a file defines, by name, as the helper calls in their
  /// body.
  private var wrappers: [String: [Call]] = [:]

  /// The wrappers' parameter names, by wrapper name.
  private var parameters: [String: [String]] = [:]

  /// The cases of a script.
  static func cases(in script: String) throws -> [TestCase] {
    let tokens = MathScriptScanner.expandingLoops(
      MathScriptScanner.inliningConstants(try TestScriptTokenizer.tokens(script)))
    var reader = Self()
    var cases: [TestCase] = []
    for item in MathScriptScanner.topLevel(tokens) {
      switch item {
      case .function(let name, let parameters, let body):
        if !body.isEmpty { reader.wrappers[name] = body }
        reader.parameters[name] = parameters
      case .call(let call):
        cases += reader.testCases(call)
      }
    }
    return cases
  }

  private func testCases(_ call: Call) -> [TestCase] {
    let strings = call.arguments.compactMap(\.string)
    if wrappers[call.name] != nil { return wrapped(call, strings) }
    guard let first = testCase(call) else { return [] }
    // `test_nan` checks the value negated too.
    guard call.name == "test_nan", let value = strings.first else { return [first] }
    return [first, equivalent("calc(-1 * \(value))", "calc(NaN)", .number, nil)]
  }

  private func testCase(_ call: Call) -> TestCase? {
    if let read = SerializationCallReader.read(call) {
      return equivalent(read.value, read.expected, read.type, nil)
    }
    let strings = call.arguments.compactMap(\.string)
    if let value = strings.first, let (tested, expected) = Self.special(call.name, value) {
      return equivalent(tested, expected, .number, nil)
    }
    switch call.name {
    case "test_math_used", "test_math_computed", "test_math_specified":
      guard strings.count == 2 else { return nil }
      let options =
        call.arguments.lazy.compactMap { argument -> [String: String]? in
          if case .options(let options) = argument { options } else { nil }
        }.first ?? [:]
      let approximately = options["approx"].flatMap(Double.init)
      return equivalent(strings[0], strings[1], Self.type(of: options), approximately)
    case "test_invalid_value":
      guard strings.count == 2 else { return nil }
      return invalid(property: strings[0], value: strings[1], template: nil)
    case "test_computed_value":
      guard strings.count == 2 || strings.count == 3 else { return nil }
      guard let type = Self.equivalenceTypes[strings[0]] else { return nil }
      return equivalent(strings[1], strings.count == 3 ? strings[2] : strings[1], type, nil)
    case "testComputedValueGreaterOrLowerThan":
      guard strings.count == 2, let type = Self.beyondTypes[strings[0]],
        call.arguments.count == 3, case .other(let bound) = call.arguments[2],
        bound.hasPrefix("REALLY_LARGE")
      else { return nil }
      let isPositive = bound == "REALLY_LARGE"
      return TestCase(
        name: "\(strings[1]) is \(isPositive ? "at least" : "at most") \(bound) in \(strings[0])",
        check: .beyond(value: strings[1], type: type, isPositive: isPositive))
    default:
      return nil
    }
  }

  /// A call to one of the file's wrappers, read as the calls it wraps.
  private func wrapped(_ call: Call, _ strings: [String]) -> [TestCase] {
    guard let inners = wrappers[call.name], let value = strings.first else { return [] }
    return inners.flatMap { inner -> [TestCase] in
      if wrappers[inner.name] != nil {
        return wrapped(Call(name: inner.name, arguments: call.arguments), strings)
      }
      if SerializationCallReader.helpers.contains(inner.name) {
        return serialization(inner, in: call).map { [$0] } ?? []
      }
      return wrapped(inner, value: value, strings).map { [$0] } ?? []
    }
  }

  /// A serialization check inside a wrapper, its arguments bound to the wrapper call's by
  /// the wrapper's parameter names.
  private func serialization(_ inner: Call, in call: Call) -> TestCase? {
    let names = parameters[call.name] ?? []
    var bindings: [String: Argument] = [:]
    for (name, argument) in zip(names, call.arguments) where !name.isEmpty {
      bindings[name] = argument
    }
    let options =
      call.arguments.lazy.compactMap { argument -> [String: String]? in
        if case .options(let options) = argument { options } else { nil }
      }.first ?? [:]
    guard let read = SerializationCallReader.read(inner, bindings: bindings, options: options)
    else { return nil }
    return equivalent(read.value, read.expected, read.type, nil)
  }

  /// One call inside a wrapper, its first argument written in terms of the
  /// wrapper's first parameter, `value`.
  private func wrapped(_ inner: Call, value: String, _ strings: [String]) -> TestCase? {
    switch inner.name {
    case "test_math_used", "test_math_computed":
      guard strings.count >= 2 else { return nil }
      let options =
        inner.arguments.lazy.compactMap { argument -> [String: String]? in
          if case .options(let options) = argument { options } else { nil }
        }.first ?? [:]
      let tested = inner.arguments.first.map { Self.substituting(value, into: $0) } ?? value
      return equivalent(tested, strings[1], Self.type(of: options), nil)
    case "test_invalid_value":
      guard let property = inner.arguments.first?.string else { return nil }
      guard inner.arguments.count > 1 else {
        return invalid(property: property, value: value, template: nil)
      }
      if case .other(let text) = inner.arguments[1], text.contains("rotate(") {
        return invalid(property: property, value: value, template: text)
      }
      let tested = Self.substituting(value, into: inner.arguments[1])
      return invalid(property: property, value: tested, template: nil)
    case "test_computed_value":
      // `test_computed_value(property, value, computed)`, where the wrapper
      // works out `computed` from its own second argument.
      guard strings.count >= 2, inner.arguments.count > 1,
        let property = inner.arguments[0].string, let type = Self.equivalenceTypes[property]
      else { return nil }
      let tested = Self.substituting(value, into: inner.arguments[1])
      return equivalent(tested, strings[1], type, nil)
    default:
      return nil
    }
  }

  /// An inner call's argument with the wrapper's parameter in it: the
  /// parameter itself, or a template around it.
  private static func substituting(_ value: String, into argument: Argument) -> String {
    switch argument {
    case .string(let text): return text
    case .options, .orDefault: return value
    case .other(let text):
      guard text.contains("${") else { return value }
      var result = ""
      var rest = Substring(text)
      while let start = rest.range(of: "${"),
        let end = rest[start.upperBound...].firstIndex(of: "}")
      {
        result += rest[..<start.lowerBound] + value
        rest = rest[rest.index(after: end)...]
      }
      return result + rest
    }
  }

  private func equivalent(
    _ value: String, _ expected: String, _ type: ValueType, _ approximately: Double?
  ) -> TestCase {
    TestCase(
      name: "\(value) is \(expected) as <\(type.rawValue)>",
      check: .equivalent(
        value: value, expected: expected, type: type, approximately: approximately))
  }

  /// `test_invalid_value(property, value)`: properties `Style` has are
  /// used as they are, others by their value type.
  private func invalid(property: String, value: String, template: String?) -> TestCase? {
    let name = "\(value) is invalid in \(property)"
    if template?.contains("rotate(") == true || property == "rotate" {
      return TestCase(name: name, check: .invalidAs(value: value, type: .angle))
    }
    if let substitute = Self.invalidProperties[property] {
      return TestCase(name: name, check: .invalid(value: value, property: substitute))
    }
    guard let type = Self.invalidTypes[property] else { return nil }
    return TestCase(name: name, check: .invalidAs(value: value, type: type))
  }

  /// The type `numeric-testcommon.js` tests a value as: its `type` option,
  /// `<integer>` when the property is `z-index`, and `<length>` otherwise.
  private static func type(of options: [String: String]) -> ValueType {
    if let type = options["type"].flatMap(ValueType.init) { return type }
    return options["prop"] == "z-index" ? .integer : .length
  }

  /// Properties of `test_invalid_value` and the property of `Style`'s
  /// that takes the same values: `<length>` alone for the first four.
  private static let invalidProperties: [String: String] = [
    "border-left-width": "border-left-width",
    "font-weight": "font-weight",
    "height": "height",
    "letter-spacing": "border-left-width",
    "margin-left": "margin-left",
    "opacity": "opacity",
    "outline-offset": "border-left-width",
    "tab-size": "border-left-width",
    "width": "width",
    "z-index": "z-index",
  ]

  private static let invalidTypes: [String: ValueType] = [
    "transition-delay": .time
  ]

  /// The properties `testComputedValueGreaterOrLowerThan` is called with,
  /// by the type they take.
  private static let beyondTypes: [String: ValueType] = [
    "animation-duration": .time,
    "margin-left": .length,
    "transition-delay": .time,
    "width": .length,
  ]

  private static let equivalenceTypes: [String: ValueType] = [
    "letter-spacing": .length,
    "margin-left": .length,
    "width": .length,
    "z-index": .integer,
  ]

  /// The helpers for special numbers: the value they test, and what it
  /// must equal.
  private static func special(_ helper: String, _ value: String) -> (String, String)? {
    switch helper {
    case "test_minus_infinity": (value, "calc(-infinity)")
    case "test_minus_zero": ("calc(1 / \(value))", "calc(-infinity)")
    case "test_nan": (value, "calc(NaN)")
    case "test_plus_infinity": (value, "calc(infinity)")
    case "test_plus_zero": ("calc(1 / \(value))", "calc(infinity)")
    default: nil
    }
  }
}
