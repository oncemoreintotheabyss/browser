import ConformanceRunner
import Foundation
import Testing

/// JSONTestSuite's `test_parsing`, the yardstick for `JSON.parse`: every `y_` file must parse and
/// every `n_` file must throw a SyntaxError, under the ratchet in
/// `Tests/ExpectedFailures/JSONTestSuite/test_parsing.txt`. `i_` files only have to finish; they
/// are not counted (see Decisions).
@Suite struct JSONTestSuiteTests {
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
    let outcomes = counted.map { testCase in
      CaseResult(
        id: testCase.name,
        outcome: failures.contains(testCase.name)
          ? .fail(expected: "\(testCase.expectation)", actual: "otherwise") : .pass)
    }
    let ratchet = Ratchet(
      row: ReportRow(
        name: "JSONTestSuite", area: .javaScript, suite: "JSONTestSuite", path: "test_parsing"),
      folders: PackageFolders(package: Test262.packageRoot))
    try ratchet.check(outcomes)
  }
}
