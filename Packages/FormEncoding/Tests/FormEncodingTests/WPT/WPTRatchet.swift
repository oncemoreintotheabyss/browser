import ConformanceRunner
import Foundation
import Testing
import WPTSubtests
import WPTTestharness

/// Holds one upstream test file, run whole through `WPTTestharness`, to its list of expected
/// failures, on ConformanceRunner.
///
/// The file's cases are its upstream subtests, found by name with `WPTSubtests`: the page's
/// subtests are matched to them by name, one the page did not register is skipped, and the
/// harness's own case is added when the harness did not complete cleanly. A subtest the page
/// registers under a name upstream does not have fails the test. The list lives in
/// `Tests/ExpectedFailures/wpt/url/<upstream file>.txt`, one subtest name per line; a missing
/// file means none.
enum WPTRatchet {
  static let folders = PackageFolders(containing: #filePath)

  /// The web-platform-tests checkout `script/bootstrap` links.
  static let suiteFolder = folders.suites.appending(path: "wpt", directoryHint: .isDirectory)

  /// The folders `script/bootstrap` fetches: scripts are read only from these, so that the
  /// counts do not depend on what other packages fetched into the shared cache.
  static let fetchedFolders = ["resources", "url"]

  /// Why a subtest has no outcome.
  static let notRegistered = SkipReason.other("not registered by the page")

  static func check(
    _ results: TestharnessResults, path: String, sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    let file = WPTTestFile(path: path, suiteFolder: suiteFolder, fetchedFolders: fetchedFolders)
    let harnessID = TestharnessResults.harnessCaseID
    let caseResults = results.caseResults
    let subtests = caseResults.filter { $0.id != harnessID }.map {
      (name: $0.id, outcome: $0.outcome)
    }
    let (matched, unknownNames) = try WPTPortedFile(file: file).matched(
      subtests, notPorted: notRegistered)
    let harness = caseResults.filter { $0.id == harnessID }
    let row = ReportRow(
      name: "wpt url URLSearchParams", area: .url, suite: "wpt", path: path, spec: "url")
    try Ratchet(row: row, folders: folders).check(
      matched + harness, sourceLocation: sourceLocation)
    for name in unknownNames {
      Issue.record("\(path): no upstream subtest is named \(name)", sourceLocation: sourceLocation)
    }
  }
}
