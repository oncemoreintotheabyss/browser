import JavaScriptCoreEngine
import Testing
import WPTPageFetching
import WPTTestharness

@testable import FetchTestSupport

/// web-platform-tests' `mimesniff/sniffing/mislabeled-binary-resource.tentative.window.js`,
/// run whole through `WPTTestharness` against wptserve, which serves its resources with their
/// `.headers` files. Reported here: its one `fetch()` subtest, that a binary resource served
/// as `text/plain` keeps that `Content-Type`, which Fetch decides (#1632). `MIMESniffing` ports
/// the navigation subtests, so this counts only itself.
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"),
  .timeLimit(WPTPageSlots.suiteTimeLimit))
struct WPTMislabeledBinaryTests {
  static let upstreamFile = "mimesniff/sniffing/mislabeled-binary-resource.tentative.window.js"
  static let fetchSubtest =
    "Fetch: binary data served as text/plain must not be sniffed into a privileged type"

  @MainActor
  @Test func fetchSubtest() async throws {
    let page = TestharnessPage(
      path: Self.upstreamFile, root: Fixtures.package.appending(path: "Suites/wpt"))
    let results = try await page.runAgainstWPTServer()
    let outcome = results.caseResults.first { $0.id == Self.fetchSubtest }?.outcome
    let passed = outcome.map { !$0.isFailure && $0.isRun } ?? false
    let ratchet = Ratchet(upstreamPath: "wpt/\(Self.upstreamFile)", upstreamTotal: 1)
    try ratchet.check([(name: Self.fetchSubtest, passed: passed)])
  }
}
