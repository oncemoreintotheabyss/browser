import CSSParser
import Foundation
import Testing

/// The conformance ratchet for the parser, over the files of
/// css-parsing-tests that describe results the current specification still
/// produces. It works like the tokenizer's: a case either passes or is listed
/// as an expected failure, and a listed case that passes fails the test.
///
/// After making more cases pass, run
/// `CSS_PARSER_TIGHTEN_RATCHET=1 script/test` to drop them from the lists.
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
    let cases = try file.cases()
    let failing = Set(
      cases.filter { testCase in
        let expected = ParsingTestsValue.withoutNumberRepresentations(testCase.expected)
        guard let actual = parse(testCase.input) else {
          return !Self.syntaxErrors.contains(expected)
        }
        return actual != expected
      }.map(\.index))
    let expectedFailures = file.expectedFailures()
    try ConformanceResult(
      name: "css-parsing-tests",
      area: .css,
      suite: "css-parsing-tests",
      path: "\(name).json",
      passing: cases.count - failing.count,
      total: cases.count,
      upstreamTotal: cases.count,
      expectedFailures: expectedFailures.count
    ).write()

    let unexpectedFailures = failing.subtracting(expectedFailures).sorted()
    let unexpectedPasses = expectedFailures.subtracting(failing).sorted()
    #expect(unexpectedFailures.isEmpty, "\(name): not expected to fail: \(unexpectedFailures)")
    if ProcessInfo.processInfo.environment["CSS_PARSER_TIGHTEN_RATCHET"] != nil {
      try file.writeExpectedFailures(expectedFailures.intersection(failing))
    } else {
      #expect(
        unexpectedPasses.isEmpty,
        "\(name): passing, remove from the expected failures: \(unexpectedPasses)")
    }
    print("css-parsing-tests/\(name): \(cases.count - failing.count) / \(cases.count) passing")
  }
}
