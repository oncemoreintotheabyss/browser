import JavaScriptCoreEngine
import Testing
import WPTTestharness

/// Web-platform-tests' `encoding` files that need only the `TextDecoder` and `TextEncoder`
/// classes, run whole as a browser would: through `WPTTestharness`, in JavaScriptCore with
/// those classes over this package's decoders and UTF-8 encoder (`PageEncodings`), judged by
/// upstream's `testharness.js`.
@Suite struct WPTPageTests {
  static let files = [
    "api-surrogates-utf8.any.js",
    "encodeInto-tail-unmodified.any.js",
    "textdecoder-arguments.any.js",
    "textdecoder-copy.any.js",
    "textencoder-constructor-non-utf.any.js",
    "textencoder-utf16-surrogates.any.js",
  ]

  @MainActor
  @Test(arguments: files)
  func file(name: String) throws {
    let path = "encoding/" + name
    let page = TestharnessPage(path: path, root: WPTPageRatchet.suiteFolder)
    let results = try page.run(
      engine: JavaScriptCoreEngine(), selectors: NoPageSelectors(),
      computedStyle: NoPageComputedStyle(), encodings: PageEncodings())
    try WPTPageRatchet.check(results, path: path)
  }
}
