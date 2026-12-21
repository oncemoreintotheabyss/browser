import ConformanceRunner
import Foundation
import Testing
import WPTSubtests
import WPTTestharness

/// Holds one upstream test file, run whole through `WPTTestharness`, to its list of expected
/// failures, in the "wpt encoding" row.
///
/// The file's cases are its upstream subtests, found by name with `WPTSubtests`: the page's
/// subtests are matched to them by name, one the page did not register is skipped, and the
/// harness's own case is added when the harness did not complete cleanly. A subtest the page
/// registers under a name upstream does not have fails the test. The list lives in
/// `Tests/ExpectedFailures/wpt/<upstream path>.txt`, one subtest name per line; a missing
/// file means none.
enum WPTPageRatchet {
  /// The web-platform-tests checkout `script/bootstrap` links.
  static let suiteFolder = Fixtures.packageRoot.appending(
    path: "Suites/wpt", directoryHint: .isDirectory)

  /// Why a subtest has no outcome.
  static let notRegistered = SkipReason.other("not registered by the page")

  static func check(
    _ results: TestharnessResults, path: String, sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    #expect(
      WPTFilesRun.paths.contains(path),
      "\(path) is run: list it in WPTFilesRun, so it is not reported as not run yet",
      sourceLocation: sourceLocation)
    let file = WPTTestFile(
      path: path, suiteFolder: suiteFolder, fetchedFolders: WPTNotRunYetTests.fetchedFolders)
    let harnessID = TestharnessResults.harnessCaseID
    let caseResults = results.caseResults
    let subtests = caseResults.filter { $0.id != harnessID }.map {
      (name: $0.id, outcome: $0.outcome)
    }
    let (matched, unknownNames) = try WPTPortedFile(file: file).matched(
      subtests, notPorted: notRegistered)
    let harness = caseResults.filter { $0.id == harnessID }
    try Ratchet(row: ConformanceRatchet.row(path)).check(
      matched + harness, sourceLocation: sourceLocation)
    for name in unknownNames {
      Issue.record("\(path): no upstream subtest is named \(name)", sourceLocation: sourceLocation)
    }
  }
}
