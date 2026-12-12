import Foundation
import Testing

/// Conformance against test262. See "Conformance" in the package's `AGENT.md`.
@Suite struct Test262Tests {
  private static let isRecording =
    ProcessInfo.processInfo.environment["JSPARSER_RECORD_EXPECTED_FAILURES"] != nil

  @Test func suiteIsFetched() {
    #expect(!Test262.directories().isEmpty, "Run script/bootstrap to fetch test262.")
  }

  /// Every negative syntax test must be rejected, and every other test must parse, in each mode its
  /// flags call for. The whole suite is parsed once and scored under both ratchets.
  @Test func testsParseOrAreRejected() throws {
    let results = Test262.scoreDirectories()
    let upstream = Test262.upstreamRunCounts()
    try check(
      results.mapValues(\.parse),
      against: ExpectedFailures(list: "Parse"),
      upstreamTotal: upstream.parse)
    try check(
      results.mapValues(\.reject),
      against: ExpectedFailures(list: "Reject"),
      upstreamTotal: upstream.reject)
  }

  private func check(
    _ results: [String: Test262.Tally], against expected: ExpectedFailures, upstreamTotal: Int
  ) throws {
    if Self.isRecording {
      try expected.record(results)
    }
    let (runCount, passCount) = expected.check(results)
    print("test262 \(expected.list): \(passCount) / \(runCount) passing")
    let expectedFailureCount = expected.directories().reduce(0) {
      $0 + expected.runs(in: $1).count
    }
    try ConformanceResult(
      name: "test262 \(expected.list.lowercased())",
      area: .javaScript,
      suite: "test262",
      path: "test",
      passing: passCount,
      total: runCount,
      upstreamTotal: upstreamTotal,
      expectedFailures: expectedFailureCount
    ).write()
  }
}
