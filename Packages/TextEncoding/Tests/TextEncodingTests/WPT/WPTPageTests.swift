import DocumentEncodings
import JavaScriptCoreEngine
import Testing
import WPTTestharness

/// Web-platform-tests' `encoding` files that need only the `TextDecoder` and `TextEncoder`
/// classes and their streams, run whole as a browser would: through `WPTTestharness`, in
/// JavaScriptCore with those classes over this package's decoders and UTF-8 encoder
/// (`PageEncodings`), judged by upstream's `testharness.js`. `streams/realms.window.js` and
/// `streams/invalid-realm.window.js` need frames, so they do not run yet.
@Suite struct WPTPageTests {
  static let files = [
    "api-surrogates-utf8.any.js",
    "encodeInto-tail-unmodified.any.js",
    "encodeInto.any.js",
    "streams/backpressure.any.js",
    "streams/decode-attributes.any.js",
    "streams/decode-bad-chunks.any.js",
    "streams/decode-ignore-bom.any.js",
    "streams/decode-incomplete-input.any.js",
    "streams/decode-non-utf8.any.js",
    "streams/decode-split-character.any.js",
    "streams/decode-utf8.any.js",
    "streams/encode-bad-chunks.any.js",
    "streams/encode-utf8.any.js",
    "streams/readable-writable-properties.any.js",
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
