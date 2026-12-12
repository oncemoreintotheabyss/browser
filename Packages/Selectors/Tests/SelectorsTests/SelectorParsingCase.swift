import Selectors

/// One subtest of a web-platform-tests `css/selectors/parsing` file: a
/// selector that must parse and serialize to one of a few strings, or must
/// not parse. Made from a call to one of the helpers those files use, as
/// ``TestScript`` reads it.
struct SelectorParsingCase {
  enum Expectation: Equatable {
    /// Valid, serializing to one of these. `forgiving` is for a selector
    /// valid only because an invalid part of it is forgiven.
    case valid([String], forgiving: Bool)
    case invalid
    /// A subtest this reader cannot run, which fails.
    case unsupported(String)
  }

  /// The subtest's name, as testharness.js reports it, with line breaks
  /// written as `\n` so that it fits on one line of an expected-failure
  /// list.
  var name: String
  var selector: String
  var expectation: Expectation

  /// The helpers whose calls are subtests: `css/support/parsing-testcommon.js`'s,
  /// the ones `parse-anplusb.html` and `parse-is-where.html` declare, and
  /// testharness.js's `test`.
  static let helpers: Set<String> = [
    "assert_invalid_selector",
    "assert_selector_serializes_to",
    "assert_valid",
    "test",
    "test_invalid_selector",
    "test_valid_forgiving_selector",
    "test_valid_selector",
  ]

  init(name: String, selector: String, expectation: Expectation) {
    self.name = name.replacing("\n", with: "\\n")
    self.selector = selector
    self.expectation = expectation
  }

  /// What is wrong with how the parser treats the selector, or `nil` when
  /// it does what the subtest expects: a valid selector parses, serializes
  /// to an accepted string, and that string serializes to itself.
  ///
  /// Not checked: `CSS.supports(selector(...))`, which a forgivingly valid
  /// selector fails. The parser drops what it forgives, so such a selector
  /// cannot serialize as the tests expect anyway.
  func problem() -> String? {
    let parser = SelectorParser()
    switch expectation {
    case .unsupported(let reason):
      return reason
    case .invalid:
      return parser.parseSelectorList(selector).map { "parsed as \($0.serialization)" }
    case .valid(let serializations, _):
      guard let serialization = parser.parseSelectorList(selector)?.serialization else {
        return "did not parse"
      }
      guard serializations.contains(serialization) else {
        return "serialized as \(serialization), not \(serializations)"
      }
      guard parser.parseSelectorList(serialization)?.serialization == serialization else {
        return "\(serialization) does not serialize to itself"
      }
      return nil
    }
  }

  /// The subtests a helper call makes.
  static func cases(for call: TestScript.Call) -> [Self] {
    let arguments = call.arguments
    let selector = arguments.first??.text ?? ""
    let quoted = quote(selector)
    switch call.name {
    case "assert_invalid_selector":
      return [Self(name: selector + " should not parse", selector: selector, expectation: .invalid)]
    case "assert_selector_serializes_to":
      let serialization = arguments.dropFirst().first??.text ?? ""
      let name = selector + " should be parsed and serialized correctly"
      return [
        Self(name: name, selector: selector, expectation: .valid([serialization], forgiving: false))
      ]
    case "assert_valid":
      return isWhereCases(arguments)
    case "test_invalid_selector":
      return [
        Self(
          name: quoted + " should be an invalid selector", selector: selector, expectation: .invalid
        )
      ]
    case "test_valid_forgiving_selector", "test_valid_selector":
      let serializations = Self.serializations(arguments.dropFirst().first ?? nil, of: selector)
      let forgiving = call.name == "test_valid_forgiving_selector"
      let expectation = Expectation.valid(serializations, forgiving: forgiving)
      return [
        Self(
          name: quoted + " should be a valid selector", selector: selector, expectation: expectation
        )
      ]
    default:
      let name = arguments.dropFirst().first??.text ?? "unnamed \(call.name)()"
      return [
        Self(name: name, selector: "", expectation: .unsupported("\(call.name)() is not run"))
      ]
    }
  }

  /// What a serialization argument accepts: one string, any of an array of
  /// strings, or, when there is none, the selector itself.
  private static func serializations(_ argument: TestScriptValue??, of selector: String) -> [String]
  {
    switch argument {
    case .some(.some(.string(let text))): [text]
    case .some(.some(.array(let elements))): elements.compactMap(\.text)
    case .some(.some(.null)), .none: [selector]
    default: []
    }
  }

  /// `parse-is-where.html`'s `assert_valid(valid, pattern, expectedPattern,
  /// description)`: the pattern with `{}` replaced by `:is` and by `:where`,
  /// each a valid selector when `valid` is true and a forgivingly valid one
  /// when it is false.
  private static func isWhereCases(_ arguments: [TestScriptValue?]) -> [Self] {
    let valid = arguments.first ?? nil
    let pattern = arguments.dropFirst().first??.text ?? ""
    let expectedPattern = arguments.dropFirst(2).first??.text ?? pattern
    return ["is", "where"].map { pseudo in
      let selector = replacingFirst("{}", in: pattern, with: ":" + pseudo)
      let serialization = replacingFirst("{}", in: expectedPattern, with: ":" + pseudo)
      let expectation = Expectation.valid([serialization], forgiving: valid != .boolean(true))
      return Self(
        name: quote(selector) + " should be a valid selector", selector: selector,
        expectation: expectation)
    }
  }

  /// JavaScript's `String.prototype.replace` with a string pattern: the
  /// first occurrence only.
  private static func replacingFirst(_ target: String, in text: String, with replacement: String)
    -> String
  {
    guard let range = text.range(of: target) else { return text }
    return text.replacingCharacters(in: range, with: replacement)
  }

  /// `JSON.stringify` of a string.
  static func quote(_ text: String) -> String {
    var quoted = "\""
    for scalar in text.unicodeScalars {
      switch scalar {
      case "\"": quoted += "\\\""
      case "\\": quoted += "\\\\"
      case "\n": quoted += "\\n"
      case "\r": quoted += "\\r"
      case "\t": quoted += "\\t"
      case "\u{08}": quoted += "\\b"
      case "\u{0C}": quoted += "\\f"
      case "\u{00}"..."\u{1F}":
        let digits = String(scalar.value, radix: 16)
        quoted += "\\u" + String(repeating: "0", count: 4 - digits.count) + digits
      default: quoted.unicodeScalars.append(scalar)
      }
    }
    return quoted + "\""
  }
}
