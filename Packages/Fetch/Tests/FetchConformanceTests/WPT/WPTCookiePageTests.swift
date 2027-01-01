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
    "cookies/samesite/about-blank-nested.https.html",
    "cookies/samesite/about-blank-subresource.https.html",
    "cookies/samesite/about-blank-toplevel.https.html",
    "cookies/samesite/fetch.https.html",
    "cookies/samesite/form-get-blank-reload.https.html",
    "cookies/samesite/form-get-blank.https.html",
    "cookies/samesite/form-post-blank-reload.https.html",
    "cookies/samesite/form-post-blank.https.html",
    "cookies/samesite/iframe-reload.https.html",
    "cookies/samesite/iframe.document.https.html",
    "cookies/samesite/iframe.https.html",
    "cookies/samesite/img.https.html",
    "cookies/samesite/sandbox-allow-same-site-none-cookies-value.tentative.https.html",
    "cookies/samesite/sandbox-iframe-nested.https.html",
    "cookies/samesite/sandbox-iframe-subresource.https.html",
    "cookies/samesite/setcookie-lax.https.html",
    "cookies/samesite/setcookie-navigation.https.html",
    "cookies/samesite/window-open-reload.https.html",
    "cookies/samesite/window-open.https.html",
  ]

  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    try await WPTPageRun(path: path).check()
  }
}
