import Foundation
import Testing

/// The conformance ratchet: each upstream suite file has a list of the tests expected to fail
/// in `Tests/ExpectedFailures/`, at `cache-tests/<suite id>.txt`. A missing list means no
/// expected failures. A failure not on the list fails the run, and so does a listed test that
/// passes, so the lists only shrink.
///
/// Set `HTTPCACHE_UPDATE_EXPECTED_FAILURES` to rewrite the lists instead of checking them;
/// check that the diff only removes lines.
struct Ratchet {
  static let expectedFailures = Fixtures.package.appending(path: "Tests/ExpectedFailures")

  static let isUpdating =
    ProcessInfo.processInfo.environment["HTTPCACHE_UPDATE_EXPECTED_FAILURES"] != nil

  /// The suite file's id: `cc-freshness`.
  let suiteID: String

  var upstreamPath: String { "cache-tests/\(suiteID)" }
  var listURL: URL { Self.expectedFailures.appending(path: upstreamPath + ".txt") }

  /// Checks the outcome of every test of the suite file, in order, and prints the
  /// conformance line.
  func check(_ outcomes: [(name: String, passed: Bool)]) throws {
    let failures = outcomes.filter { !$0.passed }.map(\.name)
    let passing = outcomes.count - failures.count
    print("CONFORMANCE \(upstreamPath): \(passing)/\(outcomes.count) passing")
    let expected = read()
    // A suite file with no test a browser's cache runs (`auth`: every test is for shared
    // caches) has nothing to measure, and the report refuses a result of none of none.
    if !outcomes.isEmpty {
      try ConformanceResult(
        name: "cache-tests",
        area: .networking,
        suite: "cache-tests",
        path: suiteID,
        passing: passing,
        total: outcomes.count,
        upstreamTotal: outcomes.count,
        expectedFailures: expected.count
      ).write()
    }
    if Self.isUpdating {
      try write(failures)
      return
    }
    for name in failures where !expected.contains(name) {
      Issue.record("\(upstreamPath): unexpected failure: \(name)")
    }
    let passed = Set(outcomes.filter(\.passed).map(\.name))
    for name in expected.sorted() where passed.contains(name) {
      Issue.record("\(upstreamPath): unexpected pass, remove it from the list: \(name)")
    }
  }

  private func read() -> Set<String> {
    guard let text = try? String(contentsOf: listURL, encoding: .utf8) else { return [] }
    return Set(text.split(separator: "\n").map(String.init))
  }

  private func write(_ failures: [String]) throws {
    if failures.isEmpty {
      try? FileManager.default.removeItem(at: listURL)
      return
    }
    try FileManager.default.createDirectory(
      at: listURL.deletingLastPathComponent(),
      withIntermediateDirectories: true
    )
    try (failures.joined(separator: "\n") + "\n").write(
      to: listURL, atomically: true, encoding: .utf8)
  }
}
