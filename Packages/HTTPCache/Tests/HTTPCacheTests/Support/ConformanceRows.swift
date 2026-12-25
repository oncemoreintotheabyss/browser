import ConformanceRunner
import Foundation
import Testing

/// The package's conformance ratchets, on ConformanceRunner. Each upstream suite file has a
/// list of the tests expected to fail in `Tests/ExpectedFailures/`, at
/// `cache-tests/<suite id>.txt` or `wpt/<path>.txt`, and of the tests upstream has wrong in
/// `Tests/UpstreamErrata/`, at `cache-tests/<suite id>.json` or `wpt/<path>.json`.
enum ConformanceRows {
  static let folders = PackageFolders(package: Fixtures.package)

  /// Runs, checks, and reports a cache-tests suite file: `cc-freshness`. A suite file with no
  /// test a browser's cache runs (`auth`: every test is for shared caches) has nothing to
  /// measure, and the report refuses a result of none of none, so it is checked without a
  /// report.
  static func runCacheTests(_ suite: CacheTestsSuite) async throws {
    let row = ReportRow(
      name: "cache-tests", area: .networking, suite: "cache-tests", path: suite.id,
      spec: "rfc9111")
    let adapter = CacheTestsSuiteAdapter(suite: suite)
    guard !adapter.cases().isEmpty else {
      var ratchet = Ratchet(row: row, folders: folders)
      ratchet.isReported = false
      try ratchet.check([])
      return
    }
    try await Ratchet(row: row, folders: folders).run(adapter) { testCase in
      await outcome { try await CacheTestRun(testCase.input).run() }
    }
  }

  /// Runs, checks, and reports a web-platform-tests `fetch/http-cache` file in Fetch's "wpt
  /// fetch" row.
  static func runWPTHTTPCache(_ file: WPTHTTPCacheFile) async throws {
    let row = wptFetchRow("fetch/http-cache/\(file.name)")
    try await Ratchet(row: row, folders: folders).run(WPTHTTPCacheFileAdapter(file: file)) {
      testCase in
      await outcome { try await WPTHTTPCacheRun(testCase.input, page: file.page).run() }
    }
  }

  /// Checks and reports a web-platform-tests file in Fetch's "wpt fetch" row:
  /// `fetch/http-cache/heuristic.any.js`.
  static func checkWPTFetch(_ path: String, _ results: [CaseResult]) throws {
    try Ratchet(row: wptFetchRow(path), folders: folders).check(results)
  }

  static func wptFetchRow(_ path: String) -> ReportRow {
    // A tentative file is left out of the site's Standard percentage.
    ReportRow(
      name: "wpt fetch", area: .networking, suite: "wpt", path: path, spec: "fetch",
      standing: CaseStanding(webPlatformTestPath: path))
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
