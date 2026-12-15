import ConformanceRunner
import DOM
import DocumentParser
import Foundation
import JavaScriptCoreEngine
import ScriptEngineInterface
import Testing
import WPTSubtests
import WPTTestharness

/// The `fetch/api/` files that test the `Headers`, `Request`, and `Response` classes and their
/// bodies, and those that call `fetch()`, run as a browser would:
/// through `WPTTestharness`, in JavaScriptCore with the DOM
/// bindings and upstream's `testharness.js`, the classes applying this package's header rules
/// (`PageHeaderRules`), `WebURL`'s parser (`PageURLs`), `FormEncoding`'s encodings
/// (`PageForms`), and `MIMESniffing`'s parser (`PageMIMETypes`), and `fetch()` going to wptserve
/// through this package's `Fetcher` (`WPTPageFetcher`). Subtests that need `TextDecoder`, BYOB
/// readers, or `pipeTo()` fail until the realm has them, and so do pages that need `location`,
/// `URL`, frames, or wptserve's substitutions in `get-host-info.sub.js`. Every page is
/// `http://web-platform.test:8000`, so an `.https.` or `.h2.` file runs over HTTP/1.1 without
/// TLS. A subtest `WPTSubtestCounter` counts beyond those the page registered fails, so a
/// file's total does not shrink.
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"), .timeLimit(.minutes(5)))
struct WPTFetchClassesTests {
  static let files = [
    "fetch/api/abort/cache.https.any.js",
    "fetch/api/abort/general.any.js",
    "fetch/api/abort/request.any.js",
    "fetch/api/basic/accept-header.any.js",
    "fetch/api/basic/gc.any.js",
    "fetch/api/basic/header-value-combining.any.js",
    "fetch/api/basic/header-value-null-byte.any.js",
    "fetch/api/basic/historical.any.js",
    "fetch/api/basic/keepalive.any.js",
    "fetch/api/basic/mediasource.window.js",
    "fetch/api/basic/request-forbidden-headers.any.js",
    "fetch/api/basic/request-head.any.js",
    "fetch/api/basic/request-headers-nonascii.any.js",
    "fetch/api/basic/request-upload.h2.any.js",
    "fetch/api/basic/response-null-body.any.js",
    "fetch/api/basic/scheme-about.any.js",
    "fetch/api/basic/scheme-blob.sub.any.js",
    "fetch/api/basic/scheme-data.any.js",
    "fetch/api/basic/split-byte-order-mark.any.js",
    "fetch/api/basic/stream-safe-creation.any.js",
    "fetch/api/basic/text-utf8.any.js",
    "fetch/api/body/formdata.any.js",
    "fetch/api/body/mime-type.any.js",
    "fetch/api/body/textstream.any.js",
    "fetch/api/cors/cors-keepalive.any.js",
    "fetch/api/credentials/authentication-redirection-stored-credentials.window.js",
    "fetch/api/headers/header-forbidden-compression-dictionary.tentative.any.js",
    "fetch/api/headers/header-setcookie.any.js",
    "fetch/api/headers/headers-basic.any.js",
    "fetch/api/headers/headers-casing.any.js",
    "fetch/api/headers/headers-combine.any.js",
    "fetch/api/headers/headers-errors.any.js",
    "fetch/api/headers/headers-forbidden-override.any.js",
    "fetch/api/headers/headers-no-cors.any.js",
    "fetch/api/headers/headers-normalize.any.js",
    "fetch/api/headers/headers-record.any.js",
    "fetch/api/headers/headers-structure.any.js",
    "fetch/api/redirect/redirect-count.any.js",
    "fetch/api/redirect/redirect-empty-location.any.js",
    "fetch/api/redirect/redirect-keepalive.any.js",
    "fetch/api/redirect/redirect-keepalive.https.any.js",
    "fetch/api/redirect/redirect-location-escape.tentative.any.js",
    "fetch/api/redirect/redirect-location.any.js",
    "fetch/api/redirect/redirect-method.any.js",
    "fetch/api/redirect/redirect-upload.h2.any.js",
    "fetch/api/request/forbidden-method.any.js",
    "fetch/api/request/multi-globals/construct-in-detached-frame.window.js",
    "fetch/api/request/request-clone-readable-stream-body.any.js",
    "fetch/api/request/request-constructor-init-body-override.any.js",
    "fetch/api/request/request-consume-empty.any.js",
    "fetch/api/request/request-consume.any.js",
    "fetch/api/request/request-disturbed.any.js",
    "fetch/api/request/request-error.any.js",
    "fetch/api/request/request-headers.any.js",
    "fetch/api/request/request-init-002.any.js",
    "fetch/api/request/request-init-contenttype.any.js",
    "fetch/api/request/request-init-priority.any.js",
    "fetch/api/request/request-init-stream.any.js",
    "fetch/api/request/request-keepalive.any.js",
    "fetch/api/request/request-structure.any.js",
    "fetch/api/response/json.any.js",
    "fetch/api/response/response-arraybuffer-realm.window.js",
    "fetch/api/response/response-blob-realm.any.js",
    "fetch/api/response/response-cancel-stream.any.js",
    "fetch/api/response/response-clone-iframe.window.js",
    "fetch/api/response/response-clone.any.js",
    "fetch/api/response/response-consume-empty.any.js",
    "fetch/api/response/response-consume-stream.any.js",
    "fetch/api/response/response-error-from-stream.any.js",
    "fetch/api/response/response-error.any.js",
    "fetch/api/response/response-from-stream.any.js",
    "fetch/api/response/response-headers-guard.any.js",
    "fetch/api/response/response-init-001.any.js",
    "fetch/api/response/response-init-002.any.js",
    "fetch/api/response/response-init-contenttype.any.js",
    "fetch/api/response/response-static-error.any.js",
    "fetch/api/response/response-static-json.any.js",
    "fetch/api/response/response-static-redirect.any.js",
    "fetch/api/response/response-stream-bad-chunk.any.js",
    "fetch/api/response/response-stream-disturbed-1.any.js",
    "fetch/api/response/response-stream-disturbed-2.any.js",
    "fetch/api/response/response-stream-disturbed-3.any.js",
    "fetch/api/response/response-stream-disturbed-4.any.js",
    "fetch/api/response/response-stream-disturbed-5.any.js",
    "fetch/api/response/response-stream-disturbed-6.any.js",
    "fetch/api/response/response-stream-disturbed-by-pipe.any.js",
    "fetch/api/response/response-stream-with-broken-then.any.js",
  ]

  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    let server = try #require(WPTServer.current)
    let suite = Fixtures.package.appending(path: "Suites/wpt")
    let page = TestharnessPage(path: path, root: suite)
    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoPageSelectors(),
      computedStyle: NoPageComputedStyle(), headerRules: PageHeaderRules(), urls: PageURLs(),
      forms: PageForms(), mimeTypes: PageMIMETypes(),
      fetcher: try WPTPageFetcher(pageURL: page.url, server: server))
    let counted = try WPTSubtestCounter().count(WPTTestFile(path: path, suiteFolder: suite))
    let run = results.caseResults.filter(\.outcome.isRun)
    let notRegistered = counted.names.dropFirst(results.subtests.count).map {
      CaseResult(id: $0.isEmpty ? "(unnamed)" : $0, outcome: .error("not registered"))
    }
    let outcomes = (run + notRegistered).map {
      (name: Ratchet.escaped($0.id), passed: !$0.outcome.isFailure)
    }
    try Ratchet(upstreamPath: "wpt/" + path).check(outcomes)
  }
}
