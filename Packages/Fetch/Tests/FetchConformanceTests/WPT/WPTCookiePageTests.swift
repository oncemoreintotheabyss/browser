import Testing
import WPTPageFetching

/// web-platform-tests' `cookies/` pages that need a server, popups, and redirects, run whole
/// through `WPTTestharness` with the page's `document.cookie` over the store its requests use,
/// and reported in the "wpt cookies" row. Cookies runs the rest of `cookies/`; its tests cannot
/// depend on Fetch, which depends on Cookies.
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"),
  .timeLimit(WPTPageSlots.suiteTimeLimit))
struct WPTCookiePageTests {
  static let files = [
    "cookies/samesite/fetch.https.html"
  ]

  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    try await WPTPageRun(path: path).check()
  }
}
