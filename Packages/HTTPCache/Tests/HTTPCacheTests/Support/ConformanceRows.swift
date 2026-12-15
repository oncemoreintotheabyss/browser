import ConformanceRunner
import Foundation
import Testing

/// The package's conformance ratchets, on ConformanceRunner. Each upstream suite file has a
/// list of the tests expected to fail in `Tests/ExpectedFailures/`, at
/// `cache-tests/<suite id>.txt` or `wpt/<path>.txt`.
enum ConformanceRows {
  static let folders = PackageFolders(package: Fixtures.package)

  /// Checks and reports a cache-tests suite file: `cc-freshness`. A suite file with no test a
  /// browser's cache runs (`auth`: every test is for shared caches) has nothing to measure,
  /// and the report refuses a result of none of none, so it is checked without a report.
  static func checkCacheTests(_ suiteID: String, _ results: [CaseResult]) throws {
    let row = ReportRow(
      name: "cache-tests", area: .networking, suite: "cache-tests", path: suiteID,
      spec: "rfc9111")
    var ratchet = Ratchet(row: row, folders: folders)
    ratchet.isReported = !results.isEmpty
    try ratchet.check(results)
  }

  /// Checks and reports a web-platform-tests file in Fetch's "wpt fetch" row:
  /// `fetch/http-cache/heuristic.any.js`.
  static func checkWPTFetch(_ path: String, _ results: [CaseResult]) throws {
    let row = ReportRow(
      name: "wpt fetch", area: .networking, suite: "wpt", path: path, spec: "fetch")
    try Ratchet(row: row, folders: folders).check(results)
  }

  /// A test run's outcome: it passes unless the run throws, which is how a check fails.
  static func outcome(_ run: () async throws -> Void) async -> Outcome {
    do {
      try await run()
      return .pass
    } catch {
      return .fail(expected: "every check holds", actual: "\(error)")
    }
  }
}
