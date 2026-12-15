import ConformanceRunner
import Foundation
import Testing
import WPTSubtests
import WPTTestharness

/// Holds one ported upstream test file to its list of expected failures, on ConformanceRunner.
///
/// The file's cases are its upstream subtests, found by name with `WPTSubtestCases`: a subtest
/// ported here has its outcome, and the rest are skipped. A ported subtest whose name upstream
/// does not have fails the test, so a name cannot drift. The list lives in
/// `Tests/ExpectedFailures/wpt/url/<upstream file>.txt`, one subtest name per line; a missing
/// file means none.
struct WPTRatchet {
  static let folders = PackageFolders(containing: #filePath)

  /// The web-platform-tests checkout `script/bootstrap` links.
  static let suiteFolder = folders.suites.appending(path: "wpt", directoryHint: .isDirectory)

  var file: WPTFile

  func verify(sourceLocation: SourceLocation = #_sourceLocation) throws {
    let path = "url/\(file.name)"
    let ported = Dictionary(file.subtests.map { (CaseID.oneLine($0.name), $0) }) { first, _ in
      first
    }
    let upstream = try WPTSubtestCases(
      file: WPTTestFile(path: path, suiteFolder: Self.suiteFolder)
    ).cases().map(\.id)
    let results = upstream.map { id in
      CaseResult(id: id, outcome: ported[id].map(Self.outcome) ?? .skip(Self.notPorted))
    }
    let row = ReportRow(
      name: "wpt url URLSearchParams", area: .url, suite: "wpt", path: path, spec: "url")
    try Ratchet(row: row, folders: Self.folders).check(results, sourceLocation: sourceLocation)
    for id in ported.keys.sorted() where !upstream.contains(id) {
      Issue.record("\(path): no upstream subtest is named \(id)", sourceLocation: sourceLocation)
    }
  }

  /// Holds a file run whole through `WPTTestharness` to its list, as a ported file is held:
  /// the page's subtests matched to upstream's by name, one the page did not register
  /// skipped, and the harness's own case added when the harness did not complete cleanly.
  static func check(
    _ results: TestharnessResults, path: String, sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    let file = WPTTestFile(path: path, suiteFolder: suiteFolder)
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

  /// Why a subtest of a file run whole has no outcome.
  static let notRegistered = SkipReason.other("not registered by the page")

  /// Why a subtest is not ported: each port says what it leaves out.
  static let notPorted = SkipReason.needsFeature(
    "a JavaScript binding, the DOM, FormData, or a Fetch body")

  static func outcome(of subtest: WPTSubtest) -> Outcome {
    subtest.passes() ? .pass : .fail(expected: "every assertion holds", actual: "one does not")
  }
}
