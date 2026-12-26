import Testing
import WPTPageFetching

/// web-platform-tests' `url/` files that test the `URL` interfaces and fetch from wptserve,
/// run whole through `WPTTestharness` as `WPTFetchClassesTests` runs `fetch/api/`, and reported
/// in the "wpt url" row (#1608). `idlharness.any.js` fetches `/interfaces/url.idl` and checks
/// the bindings' Web IDL shape. WebURL runs the rest of `url/`; its tests cannot depend on
/// Fetch, which depends on WebURL.
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"),
  .timeLimit(WPTPageSlots.suiteTimeLimit))
struct WPTURLPageTests {
  static let files = [
    "url/idlharness.any.js"
  ]

  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    try await WPTPageRun(path: path).check()
  }
}
