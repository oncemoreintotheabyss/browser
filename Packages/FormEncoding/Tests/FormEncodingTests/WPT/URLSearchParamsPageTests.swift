import ConformanceRunner
import DocumentForms
import JavaScriptCoreEngine
import Testing
import WPTSubtests
import WPTTestharness

/// Web-platform-tests' `url/urlencoded-parser.any.js` and `url/urlsearchparams-*.any.js`
/// files, run whole as a browser would: through `WPTTestharness`, in JavaScriptCore with its
/// `URLSearchParams` and `URL` classes over this package's urlencoded parser and serializer
/// (`PageForms`) and WebURL's parser (`PageURLs`), and its `Request` and `Response` over
/// Fetch's header rules (`PageHeaderRules`) and MIMESniffing's parser (`PageMIMETypes`), and
/// UTF-8 from TextEncoding (`PageEncodings`), judged by upstream's `testharness.js`.
@Suite struct URLSearchParamsPageTests {
  static let files = [
    "urlencoded-parser.any.js",
    "urlsearchparams-append.any.js",
    "urlsearchparams-constructor.any.js",
    "urlsearchparams-delete.any.js",
    "urlsearchparams-foreach.any.js",
    "urlsearchparams-get.any.js",
    "urlsearchparams-getall.any.js",
    "urlsearchparams-has.any.js",
    "urlsearchparams-set.any.js",
    "urlsearchparams-size.any.js",
    "urlsearchparams-sort.any.js",
    "urlsearchparams-stringifier.any.js",
  ]

  @MainActor
  @Test(arguments: files)
  func file(name: String) throws {
    let path = "url/" + name
    let page = TestharnessPage(path: path, root: WPTRatchet.suiteFolder)
    let results = try page.run(
      engine: JavaScriptCoreEngine(), selectors: NoPageSelectors(),
      computedStyle: NoPageComputedStyle(), headerRules: PageHeaderRules(), urls: PageURLs(),
      forms: PageForms(), mimeTypes: PageMIMETypes(), encodings: PageEncodings())
    try WPTRatchet.check(results, path: path)
  }
}
