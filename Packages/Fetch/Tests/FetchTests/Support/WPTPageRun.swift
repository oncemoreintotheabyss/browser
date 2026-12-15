import ConformanceRunner
import JavaScriptCoreEngine
import Testing
import WPTSubtests
import WPTTestharness

/// One web-platform-tests file run whole through `WPTTestharness` against wptserve, and checked
/// against its expected-failure list: in JavaScriptCore with this package's header rules
/// (`PageHeaderRules`), `WebURL`'s parser (`PageURLs`), `FormEncoding`'s encodings
/// (`PageForms`), `MIMESniffing`'s parser (`PageMIMETypes`), and `TextEncoding`'s encodings
/// (`PageEncodings`), the page's `fetch()` and
/// `XMLHttpRequest` going to wptserve through this package's `Fetcher` (`WPTPageFetcher`).
/// A subtest `WPTSubtestCounter` counts beyond those the page registered fails, so a file's
/// total does not shrink.
@MainActor
struct WPTPageRun {
  let path: String

  func check() async throws {
    let server = try #require(WPTServer.current)
    let suite = Fixtures.package.appending(path: "Suites/wpt")
    let page = TestharnessPage(path: path, root: suite)
    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoPageSelectors(),
      computedStyle: NoPageComputedStyle(), headerRules: PageHeaderRules(), urls: PageURLs(),
      forms: PageForms(), mimeTypes: PageMIMETypes(), encodings: PageEncodings(),
      fetcher: try WPTPageFetcher(pageURL: page.url, server: server))
    let counted = try WPTSubtestCounter().count(WPTTestFile(path: path, suiteFolder: suite))
    let run = results.caseResults.filter(\.outcome.isRun)
    let notRegistered = counted.names.dropFirst(results.subtests.count).map {
      CaseResult(id: $0.isEmpty ? "(unnamed)" : $0, outcome: .error("not registered"))
    }
    let outcomes = (run + notRegistered).map {
      (name: Ratchet.escaped($0.id), passed: !$0.outcome.isFailure)
    }
    try Ratchet(upstreamPath: "wpt/" + path).check(outcomes)
  }
}
