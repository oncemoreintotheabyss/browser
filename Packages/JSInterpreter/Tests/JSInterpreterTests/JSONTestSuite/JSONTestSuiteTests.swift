import Foundation
import Testing

/// JSONTestSuite's `test_parsing`, the yardstick for `JSON.parse`: every `y_` file must parse and
/// every `n_` file must throw a SyntaxError, under the ratchet in
/// `Tests/ExpectedFailures/JSONTestSuite/test_parsing.txt`. `i_` files only have to finish; they
/// are not counted (see Decisions).
@Suite struct JSONTestSuiteTests {
  static let expectedFailuresDirectory = "JSONTestSuite/test_parsing"

  @Test func readsEveryParsingTestAsBytes() throws {
    let cases = try JSONTestCase.all()

    #expect(cases.count { $0.expectation == .accept } == 95)
    #expect(cases.count { $0.expectation == .reject } == 188)
    #expect(cases.count { $0.expectation == .either } == 35)
  }

  @Test func runsTheParsingTestsUnderTheRatchet() throws {
    let cases = try JSONTestCase.all()
    let counted = cases.filter { $0.expectation != .either }
    #expect(!counted.isEmpty, "Run script/bootstrap to fetch JSONTestSuite.")

    let failures = Set(JSONTestRun.failures(of: cases))
    let expected = ExpectedFailures().runs(in: Self.expectedFailuresDirectory)
    try ConformanceResult(
      name: "JSONTestSuite",
      area: .javaScript,
      suite: "JSONTestSuite",
      path: "test_parsing",
      passing: counted.count - failures.count,
      total: counted.count,
      upstreamTotal: counted.count,
      expectedFailures: expected.count
    ).write()

    if ProcessInfo.processInfo.environment["JSINTERPRETER_RECORD_EXPECTED_FAILURES"] != nil {
      try record(failures)
      return
    }
    for name in failures.subtracting(expected).sorted() {
      Issue.record("\(name) failed and is not in the expected failures")
    }
    for name in expected.subtracting(failures).sorted() {
      Issue.record("\(name) is in the expected failures and did not fail")
    }
  }

  /// Rewrites the list to match `failures`; read the diff before committing it.
  private func record(_ failures: Set<String>) throws {
    let url = Test262.packageRoot.appending(
      path: "Tests/ExpectedFailures/\(Self.expectedFailuresDirectory).txt")
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    let text = failures.sorted().map { $0 + "\n" }.joined()
    try text.write(to: url, atomically: true, encoding: .utf8)
  }
}
