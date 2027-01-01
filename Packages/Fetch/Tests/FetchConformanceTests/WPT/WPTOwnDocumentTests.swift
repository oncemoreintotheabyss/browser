import Testing
import WPTPageFetching

/// web-platform-tests' `fetch/` pages that test the response their own document came in, or the
/// request for it, run whole as `WPTFetchClassesTests` runs the rest, with that document
/// fetched from wptserve too (#4048).
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"),
  .timeLimit(WPTPageSlots.suiteTimeLimit))
struct WPTOwnDocumentTests {
  static let files = [
    "fetch/content-length/content-length.html",
    "fetch/metadata/navigation.https.sub.html",
  ]

  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    try await WPTPageRun(path: path, fetchesDocument: true).check()
  }
}
