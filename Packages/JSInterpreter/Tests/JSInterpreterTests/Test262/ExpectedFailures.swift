import Foundation
import Testing

/// The test262 runs known to fail, one text file per upstream directory:
/// `Tests/ExpectedFailures/<directory>.txt`, one run per line
/// (`file.js mode`), sorted.
///
/// The lists are a ratchet. A run that fails without being listed is a
/// regression, and a listed run that passes must come off the list, so the
/// lists only shrink.
struct ExpectedFailures: Sendable {
  private var root: URL { Test262.packageRoot.appending(path: "Tests/ExpectedFailures") }

  private func url(for directory: String) -> URL {
    root.appending(path: directory + ".txt")
  }

  func runs(in directory: String) -> Set<String> {
    guard let text = try? String(contentsOf: url(for: directory), encoding: .utf8) else {
      return []
    }
    return Set(text.split(separator: "\n").map(String.init))
  }

  /// Every directory that has a list, relative to test262's `test/`.
  func directories() -> [String] {
    let subpaths = (try? FileManager.default.subpathsOfDirectory(atPath: root.path)) ?? []
    return subpaths.filter { $0.hasSuffix(".txt") }.map { String($0.dropLast(4)) }.sorted()
  }

  /// Records an issue for every difference between what failed and what was
  /// expected to. Returns the runs and passes per directory.
  func check(_ results: [String: Test262.Tally]) -> [String: (runs: Int, passes: Int)] {
    var scores: [String: (runs: Int, passes: Int)] = [:]
    for directory in Set(results.keys).union(directories()).sorted() {
      let result = results[directory] ?? Test262.Tally()
      let expected = runs(in: directory)
      let actual = Set(result.failures)
      scores[directory] = (result.runCount, result.runCount - actual.count)
      for run in actual.subtracting(expected).sorted() {
        Issue.record("\(directory)/\(run) failed and is not in the expected failures")
      }
      for run in expected.subtracting(actual).sorted() {
        Issue.record("\(directory)/\(run) is in the expected failures and did not fail")
      }
    }
    return scores
  }

  /// Rewrites every list to match `results`; read the diff before
  /// committing it.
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
