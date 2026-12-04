import Foundation
import Testing

/// Conformance against test262's `test/language` and `test/built-ins`. See
/// "Conformance" in the package's `AGENT.md`.
///
/// Serialized, so the two folders never run at once: each already scores
/// its directories on several threads.
@Suite(.serialized) struct Test262Tests {
  private static let isRecording =
    ProcessInfo.processInfo.environment["JSINTERPRETER_RECORD_EXPECTED_FAILURES"] != nil

  @Test(arguments: Test262.folders) func suiteIsFetched(folder: String) {
    #expect(!Test262.directories(in: folder).isEmpty, "Run script/bootstrap to fetch test262.")
  }

  @Test func languageTestsPassOrAreExpectedToFail() throws {
    try run(folder: "language")
  }

  @Test func builtInsTestsPassOrAreExpectedToFail() throws {
    try run(folder: "built-ins")
  }

  /// Runs every test in `folder`, reports the counts, checks them against
  /// the expected failures, and prints the totals per top-level folder.
  private func run(folder: String) throws {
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
