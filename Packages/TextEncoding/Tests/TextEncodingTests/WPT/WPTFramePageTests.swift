import DocumentEncodings
import JavaScriptCoreEngine
import Testing
import WPTTestharness

/// Web-platform-tests' `encoding` files that load frames, run whole as `WPTPageTests` runs the
/// others, through the asynchronous run, whose iframes load their documents from the checkout
/// as the server would serve them (`CheckoutFetcher`). A file named `.https.` runs at
/// wptserve's HTTPS origin.
@Suite struct WPTFramePageTests {
  static let files = [
    "sharedarraybuffer.https.html",
    "streams/invalid-realm.window.js",
    "unsupported-labels.window.js",
  ]

  @MainActor
  @Test(arguments: files)
  func file(name: String) async throws {
    let path = "encoding/" + name
    let origin = name.contains(".https.") ? TestharnessPage.secureOrigin : TestharnessPage.origin
    let page = TestharnessPage(path: path, root: WPTPageRatchet.suiteFolder, origin: origin)
    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoPageSelectors(),
      computedStyle: NoPageComputedStyle(), encodings: PageEncodings(),
      fetcher: CheckoutFetcher(page: page))
    try WPTPageRatchet.check(results, path: path)
  }
}
