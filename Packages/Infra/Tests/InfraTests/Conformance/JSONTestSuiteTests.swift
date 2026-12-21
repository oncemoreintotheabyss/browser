import ConformanceRunner
import Testing

/// JSONTestSuite against "parse JSON bytes to an Infra value": each file is UTF-8 decoded, then
/// parsed, under the ratchet.
@Suite struct JSONTestSuiteTests {
  /// `test_parsing`: every `y_` file must parse and every `n_` file must fail. An `i_` file may
  /// do either; what the parser does is recorded as the reason it is skipped.
  @Test func testParsing() throws {
    let files = try JSONSuiteFile.all(in: "JSONTestSuite/test_parsing")
    #expect(!files.isEmpty, "Run script/bootstrap to fetch JSONTestSuite.")

    let results = try files.map { file in
      CaseResult(id: file.name, outcome: try Self.parsingOutcome(of: file))
    }
    try Ratchet(row: Self.row(path: "test_parsing")).check(results)
  }

  /// `test_transform`: valid JSON whose values a parser may make different things of (big
  /// numbers, repeated keys, invalid UTF-8). Every file must parse; the values are not checked,
  /// since upstream states none.
  @Test func testTransform() throws {
    let files = try JSONSuiteFile.all(in: "JSONTestSuite/test_transform")
    #expect(!files.isEmpty, "Run script/bootstrap to fetch JSONTestSuite.")

    let results = files.map { file in
      CaseResult(
        id: file.name,
        outcome: file.parsed == nil ? .fail(expected: "parses", actual: "fails") : .pass)
    }
    try Ratchet(row: Self.row(path: "test_transform")).check(results)
  }

  /// A row of this package's own: JSInterpreter's `JSONTestSuite` row measures its `JSON.parse`,
  /// and rows of one name add up on the conformance site.
  static func row(path: String) -> ReportRow {
    ReportRow(
      name: "JSONTestSuite Infra", area: .javaScript, suite: "JSONTestSuite", path: path,
      spec: "infra")
  }

  private static func parsingOutcome(of file: JSONSuiteFile) throws -> Outcome {
    let parses = file.parsed != nil
    switch file.name.prefix(2) {
    case "y_": return parses ? .pass : .fail(expected: "parses", actual: "fails")
    case "n_": return parses ? .fail(expected: "fails", actual: "parses") : .pass
    case "i_":
      let behavior = parses ? "accepts" : "rejects"
      return .skip(.other("either outcome is allowed; Infra \(behavior)"))
    default: throw UnknownPrefix(name: file.name)
    }
  }

  struct UnknownPrefix: Error {
    var name: String
  }
}
