import Testing
import WPTPageFetching

/// web-platform-tests' `beacon/` files, run whole through `WPTTestharness` against wptserve as
/// `WPTFetchClassesTests` runs `fetch/api/`, through the bindings' `navigator.sendBeacon()`, and
/// reported as "wpt beacon" (#2123), the frame subtests through the bindings' iframe windows.
/// `beacon-navigate.https.window.js` is not run: it navigates the page.
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"),
  .timeLimit(WPTPageSlots.suiteTimeLimit))
struct WPTBeaconTests {
  static let files = [
    "beacon/beacon-basic.https.window.js",
    "beacon/beacon-cors.https.window.js",
    "beacon/beacon-redirect.https.window.js",
    "beacon/beacon-url-encoding-euc-kr.https.html",
    "beacon/headers/header-content-type-and-body.html",
    "beacon/headers/header-origin-same-origin.html",
    "beacon/headers/header-referrer-no-referrer-when-downgrade.https.html",
    "beacon/headers/header-referrer-no-referrer.html",
    "beacon/headers/header-referrer-origin-when-cross-origin.html",
    "beacon/headers/header-referrer-origin.html",
    "beacon/headers/header-referrer-same-origin.html",
    "beacon/headers/header-referrer-strict-origin-when-cross-origin.https.html",
    "beacon/headers/header-referrer-strict-origin.https.html",
    "beacon/headers/header-referrer-unsafe-url.https.html",
    "beacon/idlharness.any.js",
  ]

  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    try await WPTPageRun(path: path).check()
  }
}
