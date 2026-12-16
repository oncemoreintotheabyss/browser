import Testing
import WPTSubtests

/// The rest of web-platform-tests' `fetch` and `referrer-policy` directories, and the
/// directories of the standards built on Fetch: every test file no ratchet here runs, reported
/// as not run yet with its subtests counted, so each directory's row measures its whole suite.
@Suite struct WPTNotRunYetTests {
  static let directories = [
    "beacon",
    "clear-site-data",
    "client-hints",
    "cors",
    "eventsource",
    "fetch",
    "referrer-policy",
    "subresource-integrity",
    "xhr",
  ]

  /// The upstream test files whose cases a ratchet here checks.
  static let filesRun = filesRunHere.union(WPTXMLHttpRequestTests.files)
    .union(WPTCORSPageTests.files)

  /// The upstream test files whose cases a ratchet here checks, other than the `xhr/` files:
  /// ported by hand, run whole, or run through the data file they read, whose cases are
  /// reported instead.
  static let filesRunHere: Set<String> = [
    "cors/access-control-expose-headers-parsing.window.js",
    "cors/cors-safelisted-request-header.any.js",
    "fetch/api/abort/cache.https.any.js",
    "fetch/api/abort/request.any.js",
    "fetch/api/basic/accept-header.any.js",
    "fetch/api/basic/error-after-response.any.js",
    "fetch/api/basic/gc.any.js",
    "fetch/api/basic/header-value-combining.any.js",
    "fetch/api/basic/header-value-null-byte.any.js",
    "fetch/api/basic/historical.any.js",
    "fetch/api/basic/http-response-code.any.js",
    "fetch/api/basic/integrity.sub.any.js",
    "fetch/api/basic/keepalive.any.js",
    "fetch/api/basic/mediasource.window.js",
    "fetch/api/basic/mode-no-cors.sub.any.js",
    "fetch/api/basic/mode-same-origin.any.js",
    "fetch/api/basic/referrer.any.js",
    "fetch/api/basic/request-forbidden-headers.any.js",
    "fetch/api/basic/request-head.any.js",
    "fetch/api/basic/request-headers-case.any.js",
    "fetch/api/basic/request-headers-nonascii.any.js",
    "fetch/api/basic/request-headers.any.js",
    "fetch/api/basic/request-referrer.any.js",
    "fetch/api/basic/request-upload-421.any.js",
    "fetch/api/basic/request-upload.any.js",
    "fetch/api/basic/request-upload.h2.any.js",
    "fetch/api/basic/response-null-body.any.js",
    "fetch/api/basic/response-url.sub.any.js",
    "fetch/api/basic/scheme-about.any.js",
    "fetch/api/basic/scheme-blob.sub.any.js",
    "fetch/api/basic/scheme-data.any.js",
    "fetch/api/basic/scheme-others.sub.any.js",
    "fetch/api/basic/split-byte-order-mark.any.js",
    "fetch/api/basic/status.h2.any.js",
    "fetch/api/basic/stream-response.any.js",
    "fetch/api/basic/stream-safe-creation.any.js",
    "fetch/api/basic/text-utf8.any.js",
    "fetch/api/basic/url-parsing.sub.html",
    "fetch/api/body/formdata.any.js",
    "fetch/api/body/mime-type.any.js",
    "fetch/api/body/textstream.any.js",
    "fetch/api/cors/cors-basic.any.js",
    "fetch/api/crashtests/huge-fetch.any.js",
    "fetch/api/cors/cors-cookies-redirect.any.js",
    "fetch/api/cors/cors-cookies.any.js",
    "fetch/api/cors/cors-expose-star.sub.any.js",
    "fetch/api/cors/cors-filtering.sub.any.js",
    "fetch/api/cors/cors-keepalive.any.js",
    "fetch/api/cors/cors-multiple-origins.sub.any.js",
    "fetch/api/cors/cors-no-preflight.any.js",
    "fetch/api/cors/cors-origin.any.js",
    "fetch/api/cors/cors-preflight-cache-tainted.any.js",
    "fetch/api/cors/cors-preflight-cache.any.js",
    "fetch/api/cors/cors-preflight-not-cors-safelisted.any.js",
    "fetch/api/cors/cors-preflight-redirect.any.js",
    "fetch/api/cors/cors-preflight-referrer.any.js",
    "fetch/api/cors/cors-preflight-response-validation.any.js",
    "fetch/api/cors/cors-preflight-safelist-value-size.any.js",
    "fetch/api/cors/cors-preflight-star.any.js",
    "fetch/api/cors/cors-preflight-status.any.js",
    "fetch/api/cors/cors-preflight-unterminated-body.any.js",
    "fetch/api/cors/cors-preflight.any.js",
    "fetch/api/cors/cors-redirect-credentials.any.js",
    "fetch/api/cors/cors-redirect-preflight.any.js",
    "fetch/api/cors/cors-redirect.any.js",
    "fetch/api/credentials/authentication-basic.any.js",
    "fetch/api/credentials/authentication-redirection-stored-credentials.window.js",
    "fetch/api/credentials/authentication-redirection.any.js",
    "fetch/api/credentials/cookies.any.js",
    "fetch/api/headers/header-forbidden-compression-dictionary.tentative.any.js",
    "fetch/api/headers/header-setcookie.any.js",
    "fetch/api/headers/header-values-last-event-id.any.js",
    "fetch/api/headers/header-values-normalize.any.js",
    "fetch/api/headers/header-values.any.js",
    "fetch/api/headers/headers-basic.any.js",
    "fetch/api/headers/headers-casing.any.js",
    "fetch/api/headers/headers-combine.any.js",
    "fetch/api/headers/headers-errors.any.js",
    "fetch/api/headers/headers-forbidden-override.any.js",
    "fetch/api/headers/headers-no-cors.any.js",
    "fetch/api/headers/headers-normalize.any.js",
    "fetch/api/headers/headers-record.any.js",
    "fetch/api/headers/headers-structure.any.js",
    "fetch/api/redirect/redirect-back-to-original-origin.any.js",
    "fetch/api/redirect/redirect-count.any.js",
    "fetch/api/redirect/redirect-empty-location.any.js",
    "fetch/api/redirect/redirect-keepalive.any.js",
    "fetch/api/redirect/redirect-keepalive.https.any.js",
    "fetch/api/redirect/redirect-location-escape.tentative.any.js",
    "fetch/api/redirect/redirect-location.any.js",
    "fetch/api/redirect/redirect-referrer-override.any.js",
    "fetch/api/redirect/redirect-referrer.any.js",
    "fetch/api/redirect/redirect-method.any.js",
    "fetch/api/redirect/redirect-mode.any.js",
    "fetch/api/redirect/redirect-origin.any.js",
    "fetch/api/redirect/redirect-schemes.any.js",
    "fetch/api/redirect/redirect-to-dataurl.any.js",
    "fetch/api/redirect/redirect-upload.h2.any.js",
    "fetch/api/request/forbidden-method.any.js",
    "fetch/api/request/multi-globals/construct-in-detached-frame.window.js",
    "fetch/api/request/request-bad-port.any.js",
    "fetch/api/request/request-clone-readable-stream-body.any.js",
    "fetch/api/request/request-clone.sub.html",
    "fetch/api/request/request-constructor-init-body-override.any.js",
    "fetch/api/request/request-consume-empty.any.js",
    "fetch/api/request/request-consume.any.js",
    "fetch/api/request/request-disturbed.any.js",
    "fetch/api/request/request-error.any.js",
    "fetch/api/request/request-headers.any.js",
    "fetch/api/request/request-init-001.sub.html",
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
    "fetch/api/response/response-consume.html",
    "fetch/api/response/response-error-from-stream.any.js",
    "fetch/api/response/response-error.any.js",
    "fetch/api/response/response-form-data.html",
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
    "fetch/content-encoding/br/bad-br-body.https.any.js",
    "fetch/content-encoding/br/big-br-body.https.any.js",
    "fetch/content-encoding/br/br-body.https.any.js",
    "fetch/content-encoding/gzip/bad-gzip-body.any.js",
    "fetch/content-encoding/gzip/big-gzip-body.https.any.js",
    "fetch/content-encoding/gzip/gzip-body.any.js",
    "fetch/content-encoding/zstd/bad-zstd-body.https.any.js",
    "fetch/content-encoding/zstd/big-window-zstd-body.tentative.https.any.js",
    "fetch/content-encoding/zstd/big-zstd-body.https.any.js",
    "fetch/content-encoding/zstd/zstd-body.https.any.js",
    "fetch/content-disposition/multiple-content-disposition.tentative.any.js",
    "fetch/content-disposition/multiple-content-disposition.tentative.h2.window.js",
    "fetch/content-length/api-and-duplicate-headers.any.js",
    "fetch/content-length/parsing.window.js",
    "fetch/content-length/too-long.window.js",
    "fetch/content-type/formdata.any.js",
    "fetch/content-type/multipart-malformed.any.js",
    "fetch/content-type/response.window.js",
    "fetch/cross-origin-resource-policy/fetch.any.js",
    "fetch/cross-origin-resource-policy/fetch.https.any.js",
    "fetch/cross-origin-resource-policy/scheme-restriction.any.js",
    "fetch/cross-origin-resource-policy/syntax.any.js",
    "fetch/data-urls/base64.any.js",
    "fetch/data-urls/processing.any.js",
    "fetch/h1-parsing/h1-parsing.tentative.html",
    "fetch/h1-parsing/lone-cr.window.js",
    "fetch/h1-parsing/resources-with-0x00-in-header.window.js",
    "fetch/h1-parsing/status-code.window.js",
    "fetch/metadata/fetch-preflight.https.sub.any.js",
    "fetch/metadata/fetch.https.sub.any.js",
    "fetch/metadata/generated/fetch.https.sub.html",
    "fetch/metadata/generated/fetch.sub.html",
    "fetch/metadata/trailing-dot.https.sub.any.js",
    "fetch/nosniff/parsing-nosniff.window.js",
    "fetch/orb/tentative/content-range.sub.any.js",
    "fetch/orb/tentative/known-mime-type.sub.any.js",
    "fetch/orb/tentative/nosniff.sub.any.js",
    "fetch/orb/tentative/status.sub.any.js",
    "fetch/orb/tentative/unknown-mime-type.sub.any.js",
    "fetch/range/data.any.js",
    "fetch/range/general.any.js",
    "fetch/security/1xx-response.any.js",
  ]

  /// The upstream test files another package's ratchet runs and reports in the "wpt fetch"
  /// row: `HTTPCache` runs the HTTP cache's, through `PrivateCache`.
  static let filesRunElsewhere: Set<String> = [
    "fetch/api/basic/conditional-get.any.js",
    "fetch/api/request/request-cache-default-conditional.any.js",
    "fetch/api/request/request-cache-default.any.js",
    "fetch/api/request/request-cache-force-cache.any.js",
    "fetch/api/request/request-cache-no-cache.any.js",
    "fetch/api/request/request-cache-no-store.any.js",
    "fetch/api/request/request-cache-only-if-cached.any.js",
    "fetch/api/request/request-cache-reload.any.js",
    "fetch/http-cache/304-update.any.js",
    "fetch/http-cache/cache-mode.any.js",
    "fetch/http-cache/cc-request.any.js",
    "fetch/http-cache/credentials.tentative.any.js",
    "fetch/http-cache/freshness.any.js",
    "fetch/http-cache/heuristic.any.js",
    "fetch/http-cache/invalidate.any.js",
    "fetch/http-cache/no-vary-search.tentative.any.js",
    "fetch/http-cache/partial.any.js",
    "fetch/http-cache/post-patch.any.js",
    "fetch/http-cache/status.any.js",
    "fetch/http-cache/vary.any.js",
  ]

  static let suiteFolder = Fixtures.suites.appending(path: "wpt")

  static func testFiles() throws -> [String] {
    try directories.flatMap { directory in
      try WPTTestDirectory(path: directory, suiteFolder: suiteFolder).testFiles().map(\.path)
    }
  }

  /// The test files not run, one argument each, so that they are counted in parallel:
  /// counting runs each file in JavaScriptCore.
  static let filesNotRun: [String] = ((try? testFiles()) ?? []).filter {
    !filesRun.contains($0) && !filesRunElsewhere.contains($0) && !generatedFilesRun.contains($0)
  }

  /// The generated referrer-policy files `WPTReferrerPolicyGeneratedTests` runs.
  static let generatedFilesRun = Set(ReferrerPolicyGeneratedFile.paths())

  /// The subtests upstream has in a file, counted by running it in JavaScriptCore. A file the
  /// counter finds no subtest in still holds one test; a count that is only a lower bound
  /// still keeps the row from being complete.
  static func upstreamTotal(of path: String) throws -> Int {
    let count = try WPTSubtestCounter().count(WPTTestFile(path: path, suiteFolder: suiteFolder))
    return max(1, count.count)
  }

  @Test func everyFileRunIsATestFile() throws {
    let paths = Set(try Self.testFiles())

    #expect(!Self.filesNotRun.isEmpty)
    #expect(Self.filesRun.subtracting(paths).isEmpty)
    #expect(Self.filesRunElsewhere.subtracting(paths).isEmpty)
    #expect(Self.generatedFilesRun.subtracting(paths).isEmpty)
  }

  @Test(arguments: filesNotRun)
  func reportsAFileNotRunYet(path: String) throws {
    try Ratchet(upstreamPath: "wpt/\(path)", upstreamTotal: try Self.upstreamTotal(of: path))
      .check([])
  }
}
