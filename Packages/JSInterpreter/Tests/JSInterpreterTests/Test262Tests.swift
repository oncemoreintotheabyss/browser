import Foundation
import Testing

/// Conformance against test262's `test/language`. See "Conformance" in the
/// package's `AGENT.md`.
@Suite struct Test262Tests {
  private static let isRecording =
    ProcessInfo.processInfo.environment["JSINTERPRETER_RECORD_EXPECTED_FAILURES"] != nil

  @Test func suiteIsFetched() {
    #expect(!Test262.directories().isEmpty, "Run script/bootstrap to fetch test262.")
  }

  @Test func languageTestsPassOrAreExpectedToFail() throws {
    let results = Test262.scoreDirectories()
    let expected = ExpectedFailures()
    if Self.isRecording { try expected.record(results) }
    let scores = expected.check(results)
    var folders: [String: (runs: Int, passes: Int)] = [:]
    for (directory, score) in scores {
      let parts = directory.split(separator: "/")
      let folder = parts.count > 1 ? String(parts[1]) : directory
      folders[folder, default: (0, 0)].runs += score.runs
      folders[folder, default: (0, 0)].passes += score.passes
    }
    let runs = folders.values.reduce(0) { $0 + $1.runs }
    let passes = folders.values.reduce(0) { $0 + $1.passes }
    print("test262 language: \(passes) / \(runs) passing")
    for folder in folders.keys.sorted() {
      let score = folders[folder] ?? (0, 0)
      print("test262 language/\(folder): \(score.passes) / \(score.runs)")
    }
  }
}
