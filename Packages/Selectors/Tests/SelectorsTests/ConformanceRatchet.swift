import ConformanceRunner
import Foundation
import Testing

/// The conformance ratchet for the web-platform-tests files run here, on
/// ConformanceRunner: a list of the cases expected to fail per upstream
/// file, and a check that fails on a case that fails without being listed
/// and on a listed case that passes. A pass count can then only go up.
///
/// The lists are `Tests/ExpectedFailures/wpt/<path of the upstream
/// file>.txt`, one case name per line. A file with no list has no expected
/// failures. After making more cases pass, run
/// `CONFORMANCE_RATCHET=tighten script/test` to drop them from the lists.
/// Never add a case to a list by hand.
enum ConformanceRatchet {
  /// The package's folder.
  static let packageFolder = Fixtures.folder
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  /// The pinned web-platform-tests checkout that `script/bootstrap` fetches.
  static let suite = packageFolder.appending(path: "Suites/wpt")

  /// The folders `script/bootstrap` fetches: scripts are read only from these, so that the
  /// counts do not depend on what other packages fetched into the shared cache.
  static let fetchedFolders = ["common", "css/selectors", "css/support", "resources"]

  /// The report row of one upstream file.
  static func row(_ path: String) -> ReportRow {
    ReportRow(name: "wpt css/selectors", area: .css, suite: "wpt", path: path, spec: "selectors-4")
  }

  /// Checks the cases of one upstream file, known by name and whether each
  /// failed, against its list.
  ///
  /// - Parameters:
  ///   - path: The upstream file, relative to the root of web-platform-tests.
  ///   - cases: Every case's name.
  ///   - failures: The names of the cases that failed.
  static func check(path: String, cases: [String], failures: Set<String>) throws {
    let results = cases.map { name in
      CaseResult(
        id: name,
        outcome: failures.contains(name) ? .fail(expected: "pass", actual: "fail") : .pass)
    }
    try check(path: path, results: results)
  }

  /// Checks the outcomes of one upstream file against its list.
  static func check(path: String, results: [CaseResult]) throws {
    #expect(
      WPTNotRunYetTests.filesRun.contains(path),
      "\(path) is run: list it in WPTNotRunYetTests.filesRun, so it is not reported as not run yet")
    #expect(!results.isEmpty, "\(path) has no cases")
    try Ratchet(row: row(path)).check(results)
  }
}
