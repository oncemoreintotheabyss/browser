import JavaScriptCoreEngine
import Testing
import WPTPageFetching
import WPTTestharness

extension TestharnessPage {
  /// Runs the page in JavaScriptCore with this package's rules, its fetches going to this
  /// run's wptserve (`WPTPageFetcher`), while holding one of `WPTPageSlots`' slots.
  @MainActor
  func runAgainstWPTServer() async throws -> TestharnessResults {
    let server = try #require(WPTServer.current)
    let slots = WPTPageSlots.shared
    await slots.take()
    do {
      let results = try await run(
        engine: JavaScriptCoreEngine(), selectors: NoPageSelectors(),
        computedStyle: NoPageComputedStyle(), headerRules: PageHeaderRules(), urls: PageURLs(),
        forms: PageForms(), mimeTypes: PageMIMETypes(), encodings: PageEncodings(),
        base64: PageBase64(), fetcher: try pageFetcher(server))
      await slots.give()
      return results
    } catch {
      await slots.give()
      throw error
    }
  }

  /// This package's fetcher for the page, with JSParser for opaque-response blocking.
  @MainActor
  private func pageFetcher(_ server: WPTServer) throws -> WPTPageFetcher {
    try WPTPageFetcher(
      pageURL: url, server: server, wptFolder: Fixtures.suites.appending(path: "wpt"),
      javaScriptSyntax: JSParserSyntaxCheck())
  }
}
