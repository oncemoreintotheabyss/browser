import JavaScriptCoreEngine
import Testing
import WPTTestharness

extension TestharnessPage {
  /// Runs the page in JavaScriptCore with this package's rules, its fetches going to this
  /// run's wptserve (`WPTPageFetcher`).
  @MainActor
  func runAgainstWPTServer() async throws -> TestharnessResults {
    let server = try #require(WPTServer.current)
    return try await run(
      engine: JavaScriptCoreEngine(), selectors: NoPageSelectors(),
      computedStyle: NoPageComputedStyle(), headerRules: PageHeaderRules(), urls: PageURLs(),
      forms: PageForms(), mimeTypes: PageMIMETypes(), encodings: PageEncodings(),
      fetcher: try WPTPageFetcher(pageURL: url, server: server))
  }
}
