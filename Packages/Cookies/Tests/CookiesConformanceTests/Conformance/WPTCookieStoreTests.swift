import ConformanceRunner
import Cookies
import DocumentCookies
import Foundation
import JavaScriptCoreEngine
import Testing
import WPTSubtests
import WPTTestharness
import WebURL

/// Web-platform-tests' `cookiestore` files that run in a window, run whole as a browser would:
/// through `WPTTestharness` at wptserve's HTTPS origin, in JavaScriptCore with the window's
/// `cookieStore` over this package's `ScriptCookieStore` (`PageCookieStore`), and `fetch()`
/// to the suite's `cookie_helper.py` answered against the same store (`CookieHelperServer`),
/// judged by upstream's `testharness.js`. Each file gets a fresh store.
///
/// A file's subtests are matched to upstream's by name; those only a service worker runs are
/// skipped as not registered by the page.
@Suite struct WPTCookieStoreTests {
  static let directory = "cookiestore"

  /// The test files that run in a window: the pages, `.window.js` files, and `.any.js` files
  /// whose globals include the window.
  static func filesRun() throws -> [String] {
    try WPTTestDirectory(
      path: directory, suiteFolder: Suite.url("wpt"),
      fetchedFolders: WPTNotRunYetTests.fetchedFolders
    ).testFiles()
      .filter { try $0.globals().contains("window") }
      .map(\.path)
  }

  @MainActor
  @Test func filesThatRunInAWindow() async throws {
    let files = try Self.filesRun()
    #expect(!files.isEmpty)
    for path in files {
      try await check(path)
    }
  }

  @MainActor
  private func check(_ path: String) async throws {
    let page = TestharnessPage(
      path: path, root: Suite.url("wpt"), origin: TestharnessPage.secureOrigin)
    let store = InMemoryCookieStore()
    let scripts = ScriptCookieStore(store: store, url: WebURL(page.url)!)
    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoPageSelectors(),
      computedStyle: NoPageComputedStyle(), headerRules: PageHeaderRules(), urls: PageURLs(),
      forms: PageForms(), encodings: PageEncodings(),
      cookieStore: PageCookieStore(scripts, store: store),
      documentCookies: StoredDocumentCookies(store: store),
      testDriver: StoreTestDriver(store: store),
      fetcher: CookieHelperServer(store: store, files: CheckoutFetcher(page: page)))
    try Self.check(results, path: path)
  }

  private static func check(_ results: TestharnessResults, path: String) throws {
    let file = WPTTestFile(
      path: path, suiteFolder: Suite.url("wpt"), fetchedFolders: WPTNotRunYetTests.fetchedFolders)
    let harnessID = TestharnessResults.harnessCaseID
    let subtests = results.caseResults.filter { $0.id != harnessID }.map {
      (name: $0.id, outcome: $0.outcome)
    }
    let (matched, unknownNames) = try WPTPortedFile(file: file).matched(
      subtests, notPorted: .other("not registered by the page"))
    let harness = results.caseResults.filter { $0.id == harnessID }
    let row = ReportRow(
      name: "wpt cookiestore", area: .networking, suite: "wpt", path: path, spec: "cookiestore",
      standing: CaseStanding(webPlatformTestPath: path))
    try ConformanceRunner.Ratchet(row: row, folders: Ratchet.folders).check(matched + harness)
    guard try !runsChildWindowTests(path) else { return }
    for name in unknownNames {
      Issue.record("\(path): no upstream subtest is named \(name)")
    }
  }

  /// Whether the page also reports a child window's subtests (`fetch_tests_from_window`),
  /// which upstream's count leaves out (#3752), so names it lacks are the child's.
  private static func runsChildWindowTests(_ path: String) throws -> Bool {
    let source = try String(
      contentsOf: Suite.url("wpt").appending(path: path), encoding: .utf8)
    return source.contains("fetch_tests_from_window")
  }
}
