import Testing
import WPTPageFetching

/// web-platform-tests' `fetch/fetch-later/` files, run whole through `WPTTestharness` against
/// wptserve as `WPTFetchClassesTests` runs `fetch/api/`, through the bindings' `fetchLater()`
/// (#2633). Not run: the files that put a page in the back/forward cache through
/// `RemoteContextHelper` (`activate-after`, `send-on-deactivate*`), the permissions-policy files,
/// and the worker file.
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"),
  .timeLimit(WPTPageSlots.suiteTimeLimit))
struct WPTFetchLaterTests {
  static let files = [
    "fetch/fetch-later/basic.https.window.js",
    "fetch/fetch-later/headers/header-referrer-no-referrer-when-downgrade.https.html",
    "fetch/fetch-later/headers/header-referrer-no-referrer.https.html",
    "fetch/fetch-later/headers/header-referrer-origin-when-cross-origin.https.html",
    "fetch/fetch-later/headers/header-referrer-origin.https.html",
    "fetch/fetch-later/headers/header-referrer-same-origin.https.html",
    "fetch/fetch-later/headers/header-referrer-strict-origin-when-cross-origin.https.html",
    "fetch/fetch-later/headers/header-referrer-strict-origin.https.html",
    "fetch/fetch-later/headers/header-referrer-unsafe-url.https.html",
    "fetch/fetch-later/iframe.https.window.js",
    "fetch/fetch-later/new-window.https.window.js",
    "fetch/fetch-later/non-secure.window.js",
    "fetch/fetch-later/policies/csp-allowed.https.window.js",
    "fetch/fetch-later/policies/csp-blocked.https.window.js",
    "fetch/fetch-later/policies/csp-redirect-to-blocked.https.window.js",
    "fetch/fetch-later/quota/accumulated-oversized-payload.https.window.js",
    "fetch/fetch-later/quota/cross-origin-iframe/accumulated-oversized-payload.https.window.js",
    "fetch/fetch-later/quota/cross-origin-iframe/empty-payload.https.window.js",
    "fetch/fetch-later/quota/cross-origin-iframe/max-payload.https.window.js",
    "fetch/fetch-later/quota/cross-origin-iframe/multiple-iframes.https.window.js",
    "fetch/fetch-later/quota/cross-origin-iframe/oversized-payload.https.window.js",
    "fetch/fetch-later/quota/cross-origin-iframe/sandboxed-iframe.https.window.js",
    "fetch/fetch-later/quota/cross-origin-iframe/small-payload.https.window.js",
    "fetch/fetch-later/quota/empty-payload.https.window.js",
    "fetch/fetch-later/quota/max-payload.https.window.js",
    "fetch/fetch-later/quota/multiple-origins.https.window.js",
    "fetch/fetch-later/quota/oversized-payload.https.window.js",
    "fetch/fetch-later/quota/same-origin-iframe/accumulated-oversized-payload.https.window.js",
    "fetch/fetch-later/quota/same-origin-iframe/empty-payload.https.window.js",
    "fetch/fetch-later/quota/same-origin-iframe/max-payload.https.window.js",
    "fetch/fetch-later/quota/same-origin-iframe/multiple-iframes.https.window.js",
    "fetch/fetch-later/quota/same-origin-iframe/oversized-payload.https.window.js",
    "fetch/fetch-later/quota/same-origin-iframe/sandboxed-iframe.https.window.js",
    "fetch/fetch-later/quota/same-origin-iframe/small-payload.https.window.js",
    "fetch/fetch-later/quota/small-payload.https.window.js",
    "fetch/fetch-later/send-on-discard/not-send-after-abort.https.window.js",
    "fetch/fetch-later/send-on-discard/send-multiple-with-activate-after.https.window.js",
    "fetch/fetch-later/send-on-discard/send-multiple.https.window.js",
  ]

  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    try await WPTPageRun(path: path).check()
  }
}
