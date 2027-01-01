import Testing
import WPTPageFetching

/// web-platform-tests' top-level `cors/` pages that use `XMLHttpRequest` or `fetch()` and need no
/// popups or canvas, run whole through `WPTTestharness` as `WPTXMLHttpRequestTests`
/// runs `xhr/`: in JavaScriptCore, where the bindings' `XMLHttpRequest` and `fetch()` send their
/// requests through this package's `Fetcher` to wptserve (`WPTPageFetcher`). `preflight-cache.htm` is not run: its
/// preflight cache entry expires on the wall clock while the page waits on its virtual one, so
/// it passes or fails by load (#1703). A subtest `WPTSubtestCounter` counts
/// beyond those the page registered fails, so a file's total does not shrink.
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"),
  .timeLimit(WPTPageSlots.suiteTimeLimit))
struct WPTCORSPageTests {
  /// The `cors/` pages run here.
  static let files = [
    "cors/304.htm",
    "cors/access-control-expose-headers-parsing.window.js",
    "cors/basic.htm",
    "cors/client-hint-request-headers-2.tentative.htm",
    "cors/client-hint-request-headers.htm",
    "cors/cors-safelisted-request-header.any.js",
    "cors/credentials-flag.htm",
    "cors/image-tainting-in-cross-origin-iframe.sub.html",
    "cors/late-upload-events.htm",
    "cors/origin.htm",
    "cors/preflight-failure.htm",
    "cors/redirect-origin.htm",
    "cors/redirect-preflight-2.htm",
    "cors/redirect-preflight.htm",
    "cors/redirect-userinfo.htm",
    "cors/remote-origin.htm",
    "cors/request-headers.htm",
    "cors/response-headers.htm",
    "cors/script-304.html",
    "cors/simple-requests-ch.tentative.htm",
    "cors/simple-requests.htm",
    "cors/status-async.htm",
    "cors/status-preflight.htm",
    "cors/status.htm",
  ]

  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    try await WPTPageRun(path: path).check()
  }
}
