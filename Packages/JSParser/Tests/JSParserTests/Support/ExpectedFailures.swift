import Foundation
import Testing

/// The lists of test262 runs that are known to fail, one text file per upstream directory:
/// `Tests/ExpectedFailures/<list>/<directory>.txt`, one run per line (`file.js mode`), sorted.
///
/// A list is a ratchet. A run that fails without being listed is a regression, and a listed run that
/// passes must be taken off the list, so the lists can only shrink.
struct ExpectedFailures: Sendable {
  /// The name of the list: the folder below `Tests/ExpectedFailures/`.
  let list: String

  private var root: URL {
    Test262.packageRoot.appending(path: "Tests/ExpectedFailures").appending(path: list)
  }

  private func url(for directory: String) -> URL {
    root.appending(path: directory + ".txt")
  }

  /// The runs expected to fail in `directory`.
  func runs(in directory: String) -> Set<String> {
    guard let text = try? String(contentsOf: url(for: directory), encoding: .utf8) else {
      return []
    }
    return Set(text.split(separator: "\n").map(String.init))
  }

  /// Every directory that has a list, relative to the test262 `test/` folder.
  func directories() -> [String] {
    let subpaths = (try? FileManager.default.subpathsOfDirectory(atPath: root.path)) ?? []
    return subpaths.filter { $0.hasSuffix(".txt") }.map { String($0.dropLast(4)) }.sorted()
  }

  /// Compares what failed with what was expected to, and records an issue for every difference.
  /// Returns the number of runs and the number that passed.
  func check(_ results: [String: Test262.Tally]) -> (runCount: Int, passCount: Int) {
    var runCount = 0
    var failureCount = 0
    for directory in Set(results.keys).union(directories()).sorted() {
      let result = results[directory] ?? Test262.Tally()
      let expected = runs(in: directory)
      let actual = Set(result.failures)
      runCount += result.runCount
      failureCount += actual.count
      for run in actual.subtracting(expected).sorted() {
        Issue.record("\(list): \(directory)/\(run) failed and is not in the expected failures")
      }
      for run in expected.subtracting(actual).sorted() {
        Issue.record("\(list): \(directory)/\(run) is in the expected failures and did not fail")
      }
    }
    return (runCount, runCount - failureCount)
  }

  /// Rewrites every list to match `results`. Only for taking entries off after a fix, or after moving
  /// the pinned test262 commit; read the diff before committing it.
  func record(_ results: [String: Test262.Tally]) throws {
    for directory in Set(results.keys).union(directories()) {
      let runs = (results[directory]?.failures ?? []).sorted()
      let url = url(for: directory)
      if runs.isEmpty {
        try? FileManager.default.removeItem(at: url)
      } else {
        try FileManager.default.createDirectory(
          at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try runs.map { $0 + "\n" }.joined().write(to: url, atomically: true, encoding: .utf8)
      }
    }
  }
}
