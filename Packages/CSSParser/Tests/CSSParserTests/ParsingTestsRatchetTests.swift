import CSSParser
import ConformanceRunner
import Foundation
import Testing

/// The conformance ratchet for the parser, over the files of
/// css-parsing-tests that describe results the current specification still
/// produces, on ConformanceRunner: a case either passes or is listed as an
/// expected failure, and a listed case that passes fails the test.
struct ParsingTestsRatchetTests {
  @Test func componentValueListMatchesExpectedFailures() throws {
    try expectRatchetHolds(for: "component_value_list") { input in
      var parser = CSSSyntaxParser(input)
      let values = parser.parseComponentValueList()
      return .array(ParsingTestsValue.json(values, errors: parser.parseErrors))
    }
  }

  @Test func oneComponentValueMatchesExpectedFailures() throws {
    try expectRatchetHolds(for: "one_component_value") { input in
      var parser = CSSSyntaxParser(input)
      return parser.parseComponentValue().map { ParsingTestsValue.json($0) }
    }
  }

  /// `An+B.json` expects `[A, B]`, or `null` for text that is not an An+B.
  @Test func anPlusBMatchesExpectedFailures() throws {
    try expectRatchetHolds(for: "An+B") { input in
      var parser = CSSSyntaxParser(input)
      guard let anPlusB = CSSAnPlusB(parser.parseComponentValueList()) else { return .null }
      return [.number(Double(anPlusB.step)), .number(Double(anPlusB.offset))]
    }
  }

  /// The results the suite uses for the specification's syntax error.
  private static let syntaxErrors: [JSONValue] = [
    ["error", "empty"],
    ["error", "extra-input"],
    ["error", "invalid"],
  ]

  /// - Parameter parse: Parses an input and gives the result as the suite
  ///   would write it, or `nil` for a syntax error.
  private func expectRatchetHolds(
    for name: String,
    parse: (String) -> JSONValue?
  ) throws {
    let file = ParsingTestsFile(name: name)
    let results = try file.cases().map { testCase in
      let expected = ParsingTestsValue.withoutNumberRepresentations(testCase.expected)
      let actual = parse(testCase.input)
      let passed = actual.map { $0 == expected } ?? Self.syntaxErrors.contains(expected)
      let outcome: Outcome =
        passed
        ? .pass
        : .fail(expected: "\(expected)", actual: actual.map { "\($0)" } ?? "a syntax error")
      return CaseResult(id: "\(testCase.index)", outcome: outcome)
    }
    try file.ratchet.check(results)
  }
}
