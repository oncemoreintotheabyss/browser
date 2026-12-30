import ConformanceRunner
import JavaScriptCoreEngine
import Testing
import WPTSubtests
import WPTTestharness

/// The files of web-platform-tests' `urlpattern` folder whose cases are written in the script,
/// run whole as a browser would: through `WPTTestharness`, in JavaScriptCore with its
/// `URLPattern` class over this package (`PageURLPatterns`) and its `URL` class over WebURL
/// (`PageURLs`) and FormEncoding (`PageForms`), judged by upstream's `testharness.js`.
///
/// The harness's own case is added when it did not complete cleanly.
@Suite struct URLPatternPageTests {
  static let files = [
    "urlpattern-constructor.any.js",
    "urlpattern-detached-frame-regexp.html",
    "urlpattern-empty-regexp-group.html",
    "urlpattern-hasregexpgroups.any.js",
  ]

  @MainActor
  @Test(arguments: files)
  func file(name: String) throws {
    let path = "urlpattern/" + name
    let suiteFolder = WPTURLPatternNotRunYetTests.directory.suiteFolder
    let page = TestharnessPage(path: path, root: suiteFolder)
    let results = try page.run(
      engine: JavaScriptCoreEngine(), selectors: NoPageSelectors(),
      computedStyle: NoPageComputedStyle(), urls: PageURLs(), urlPatterns: PageURLPatterns(),
      forms: PageForms())
    let harnessID = TestharnessResults.harnessCaseID
    let subtests = results.caseResults.filter { $0.id != harnessID }
    let (matched, unknownNames) = try WPTPortedFile(
      file: WPTTestFile(
        path: path, suiteFolder: suiteFolder,
        fetchedFolders: WPTURLPatternNotRunYetTests.fetchedFolders)
    ).matched(subtests.map { (name: $0.id, outcome: $0.outcome) }, notPorted: Self.notRegistered)
    let harness = results.caseResults.filter { $0.id == harnessID }
    let row = ReportRow(
      name: "wpt urlpattern", area: .url, suite: "wpt", path: path, spec: "urlpattern",
      standing: CaseStanding(webPlatformTestPath: path))
    try Ratchet(row: row, folders: ConformanceRatchet.folders).check(matched + harness)
    #expect(unknownNames.isEmpty, "\(path): no upstream subtest is named \(unknownNames)")
  }

  /// Why a subtest has no outcome.
  static let notRegistered = SkipReason.other("not registered by the page")
}
