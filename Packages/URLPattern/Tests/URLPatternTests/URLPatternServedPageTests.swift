import ConformanceRunner
import JavaScriptCoreEngine
import PageFetching
import Testing
import WPTPageFetching
import WPTSubtests
import WPTTestharness

/// The files of web-platform-tests' `urlpattern` folder that fetch their cases from
/// `resources/`, run whole as `URLPatternPageTests` runs the
/// others, with the page's `fetch()` going to this run's wptserve through Fetch's
/// `WPTPageFetcher`, under Fetch's header rules (`PageHeaderRules`) (#1931).
///
/// The harness's own case is added when it did not complete cleanly.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct URLPatternServedPageTests {
  static let files = [
    "urlpattern-compare.tentative.any.js",
    "urlpattern-compare.tentative.https.any.js",
    "urlpattern-generate.tentative.any.js",
    "urlpattern.any.js",
    "urlpattern.https.any.js",
  ]

  @MainActor
  @Test(arguments: files)
  func file(name: String) async throws {
    let path = "urlpattern/" + name
    let suiteFolder = WPTURLPatternNotRunYetTests.directory.suiteFolder
    let origin = name.contains(".https.") ? TestharnessPage.secureOrigin : TestharnessPage.origin
    let page = TestharnessPage(path: path, root: suiteFolder, origin: origin)
    let server = try #require(WPTServer.current)
    let fetcher = try WPTPageFetcher(pageURL: page.url, server: server, wptFolder: suiteFolder)
    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoPageSelectors(),
      computedStyle: NoPageComputedStyle(), headerRules: PageHeaderRules(), urls: PageURLs(),
      urlPatterns: PageURLPatterns(), forms: PageForms(), encodings: PageEncodings(),
      fetcher: fetcher)
    let harnessID = TestharnessResults.harnessCaseID
    let subtests = results.caseResults.filter { $0.id != harnessID }
    let (matched, unknownNames) = try WPTPortedFile(
      file: WPTTestFile(
        path: path, suiteFolder: suiteFolder,
        fetchedFolders: WPTURLPatternNotRunYetTests.fetchedFolders)
    ).matched(
      subtests.map { (name: $0.id, outcome: $0.outcome) },
      notPorted: URLPatternPageTests.notRegistered)
    let harness = results.caseResults.filter { $0.id == harnessID }
    let row = ReportRow(
      name: "wpt urlpattern", area: .url, suite: "wpt", path: path, spec: "urlpattern",
      standing: CaseStanding(webPlatformTestPath: path))
    try Ratchet(row: row, folders: ConformanceRatchet.folders).check(matched + harness)
    #expect(unknownNames.isEmpty, "\(path): no upstream subtest is named \(unknownNames)")
  }
}
