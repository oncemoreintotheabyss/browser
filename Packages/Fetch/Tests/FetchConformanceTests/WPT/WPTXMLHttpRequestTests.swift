import Testing
import WPTPageFetching

/// web-platform-tests' `xhr/` files that need no workers, popups, or XHTML parsing, run whole
/// through `WPTTestharness` as `WPTFetchClassesTests` runs `fetch/api/`: in JavaScriptCore,
/// where the bindings' `XMLHttpRequest` sends its requests through this package's `Fetcher` to
/// wptserve (`WPTPageFetcher`). A subtest `WPTSubtestCounter` counts beyond those the page registered fails,
/// so a file's total does not shrink.
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"),
  .timeLimit(WPTPageSlots.suiteTimeLimit))
struct WPTXMLHttpRequestTests {
  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    try await WPTPageRun(path: path).check()
  }
}
