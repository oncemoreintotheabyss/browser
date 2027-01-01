import Testing
import WPTSubtests

@testable import FetchTestSupport

/// The rest of web-platform-tests' `fetch` and `referrer-policy` directories, the directories
/// of the standards built on Fetch, and those of a body's types (`FileAPI`, `streams`): every
/// test file no ratchet here runs, reported as not run yet with its subtests counted, so each
/// directory's row measures its whole suite.
@Suite struct WPTNotRunYetTests {
  static let directories = [
    "FileAPI",
    "beacon",
    "clear-site-data",
    "client-hints",
    "cors",
    "eventsource",
    "fetch",
    "referrer-policy",
    "streams",
    "subresource-integrity",
    "xhr",
  ]

  /// The upstream test files whose cases a ratchet here checks.
  static let filesRun = filesRunHere.union(WPTXMLHttpRequestTests.files)
    .union(WPTCORSPageTests.files).union(WPTFetchClassesTests.files)
    .union(WPTFileAPITests.files).union(WPTStreamsTests.files).union(WPTURLPageTests.files)
    .union(WPTEventSourceTests.files).union(WPTSubresourceIntegrityTests.files)
    .union(WPTBeaconTests.files).union(WPTReferrerPolicyFrameTests.files)
    .union(WPTFetchLaterTests.files).union(WPTCookiePageTests.files)

  /// The upstream test files whose cases a ratchet here checks, other than the pages run whole
  /// (`WPTFetchClassesTests`, `WPTXMLHttpRequestTests`, `WPTCORSPageTests`): ported by hand, or
  /// run through the data file they read, whose cases are reported instead.
  static let filesRunHere: Set<String> = [
    "fetch/api/basic/error-after-response.any.js",
    "fetch/api/basic/stream-response.any.js",
    "fetch/api/crashtests/huge-fetch.any.js",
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
    // The url/ and cookies/ files run here go in the "wpt url" and "wpt cookies" rows, whose
    // other files WebURL and Cookies count.
    let otherFiles = try ["cookies", "url"].flatMap { directory in
      try WPTTestDirectory(path: directory, suiteFolder: Self.suiteFolder).testFiles()
    }
    let paths = Set(try Self.testFiles()).union(otherFiles.map(\.path))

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
