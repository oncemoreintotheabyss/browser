import Cookies
import DocumentCookies
import JavaScriptCoreEngine
import Testing
import WPTTestharness

/// Web-platform-tests' `cookies/` pages that set a cookie with `document.cookie` and read it
/// back with a `test_driver` command, run whole as `WPTCookieStoreTests` runs `cookiestore/`:
/// through `WPTTestharness` in JavaScriptCore, both over the same store (`StoreTestDriver`).
@Suite struct WPTTestDriverCookieTests {
  static let files = [
    "cookies/samesite/get_all_cookies-default-samesite.html",
    "cookies/samesite/get_named_cookie-default-samesite.html",
  ]

  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    let page = TestharnessPage(path: path, root: Suite.url("wpt"))
    let store = InMemoryCookieStore()
    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoPageSelectors(),
      computedStyle: NoPageComputedStyle(), urls: PageURLs(), forms: PageForms(),
      documentCookies: StoredDocumentCookies(store: store),
      testDriver: StoreTestDriver(store: store), fetcher: CheckoutFetcher(page: page))

    let outcomes = results.caseResults.map {
      Outcome(name: $0.id, passed: !$0.outcome.isFailure)
    }
    try WPTNotRunYetTests.check(outcomes, upstreamFile: path)
  }
}
