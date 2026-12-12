import Testing

/// JSONTestSuite's `test_parsing`, the yardstick for `JSON.parse`. Counted, not run yet: every
/// `y_` and `n_` file is upstream, and `i_` files are left out (see Decisions).
@Suite struct JSONTestSuiteTests {
  @Test func readsEveryParsingTestAsBytes() throws {
    let cases = try JSONTestCase.all()

    #expect(cases.count { $0.expectation == .accept } == 95)
    #expect(cases.count { $0.expectation == .reject } == 188)
    #expect(cases.count { $0.expectation == .either } == 35)
  }

  @Test func reportsTheParsingTestsAsNotRunYet() throws {
    let cases = try JSONTestCase.all()
    let upstreamTotal = cases.count { $0.expectation != .either }

    #expect(upstreamTotal > 0, "Run script/bootstrap to fetch JSONTestSuite.")
    try ConformanceResult(
      name: "JSONTestSuite",
      area: .javaScript,
      suite: "JSONTestSuite",
      path: "test_parsing",
      passing: 0,
      total: 0,
      upstreamTotal: upstreamTotal,
      expectedFailures: 0
    ).write()
  }
}
