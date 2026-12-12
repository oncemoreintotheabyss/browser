import Foundation
import Testing

/// Conformance against test262's `test/language`, `test/built-ins`, and
/// `test/annexB`, with `test/intl402` and `test/staging` counted but not
/// run. See
/// "Conformance" in the package's `AGENT.md`.
///
/// Serialized, so the folders never run at once: each already scores
/// its directories on several threads.
@Suite(.serialized) struct Test262Tests {
  private static let isRecording =
    ProcessInfo.processInfo.environment["JSINTERPRETER_RECORD_EXPECTED_FAILURES"] != nil

  @Test(arguments: Test262.folders) func suiteIsFetched(folder: String) {
    #expect(!Test262.directories(in: folder).isEmpty, "Run script/bootstrap to fetch test262.")
  }

  @Test func languageTestsPassOrAreExpectedToFail() throws {
    try run(folder: "language", upstreamTotal: Test262.upstreamRunCount(in: "language"))
  }

  @Test func builtInsTestsPassOrAreExpectedToFail() throws {
    try run(folder: "built-ins", upstreamTotal: Test262.upstreamRunCount(in: "built-ins"))
  }

  @Test func annexBTestsPassOrAreExpectedToFail() throws {
    try run(folder: "annexB", upstreamTotal: Test262.upstreamRunCount(in: "annexB"))
  }

  /// intl402 is counted, not run: there is no Intl, so nearly every run
  /// fails, and running them would cost CI a minute.
  @Test func intl402TestsAreCounted() throws {
    try count(folder: "intl402")
  }

  /// staging is counted, not run yet: its tests are for proposals and
  /// engine-contributed tests not yet moved into the other folders.
  @Test func stagingTestsAreCounted() throws {
    try count(folder: "staging")
  }

  /// Reports `folder` with no runs and the upstream total read from its
  /// front matter.
  private func count(folder: String) throws {
    let upstreamTotal = Test262.upstreamRunCount(in: folder)
    #expect(upstreamTotal > 0, "Run script/bootstrap to fetch test262.")
    guard !Test262.isPartial else { return }
    try ConformanceResult(
      name: "test262 \(folder)",
      area: .javaScript,
      suite: "test262",
      path: "test/\(folder)",
      passing: 0,
      total: 0,
      upstreamTotal: upstreamTotal,
      expectedFailures: 0
    ).write()
  }

  /// Runs every test in `folder`, reports the counts, checks them against
  /// the expected failures, and prints the totals per top-level folder.
  private func run(folder: String, upstreamTotal: Int? = nil) throws {
    let results = Test262.scoreDirectories(in: folder)
    let expected = ExpectedFailures()
    if Self.isRecording { try expected.record(results, in: folder) }
    let expectedFailureCount = expected.directories(in: folder).reduce(0) {
      $0 + expected.runs(in: $1).count
    }
    let runCount = results.values.reduce(0) { $0 + $1.runCount }
    let failureCount = results.values.reduce(0) { $0 + $1.failures.count }
    if !Test262.isPartial {
      try ConformanceResult(
        name: "test262 \(folder)",
        area: .javaScript,
        suite: "test262",
        path: "test/\(folder)",
        passing: runCount - failureCount,
        total: runCount,
        upstreamTotal: upstreamTotal,
        expectedFailures: expectedFailureCount
      ).write()
    }
    let scores = expected.check(results, in: folder)
    printTotals(scores, folder: folder)
  }

  private func printTotals(_ scores: [String: (runs: Int, passes: Int)], folder: String) {
    var subfolders: [String: (runs: Int, passes: Int)] = [:]
    for (directory, score) in scores {
      let parts = directory.split(separator: "/")
      let subfolder = parts.count > 1 ? String(parts[1]) : directory
      subfolders[subfolder, default: (0, 0)].runs += score.runs
      subfolders[subfolder, default: (0, 0)].passes += score.passes
    }
    let runs = subfolders.values.reduce(0) { $0 + $1.runs }
    let passes = subfolders.values.reduce(0) { $0 + $1.passes }
    print("test262 \(folder): \(passes) / \(runs) passing")
    for subfolder in subfolders.keys.sorted() {
      let score = subfolders[subfolder] ?? (0, 0)
      print("test262 \(folder)/\(subfolder): \(score.passes) / \(score.runs)")
    }
  }
}
