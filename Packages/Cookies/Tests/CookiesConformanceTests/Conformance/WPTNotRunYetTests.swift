import Foundation
import Testing
import WPTSubtests

/// The rest of web-platform-tests' `cookies` directory: every test file no ratchet here runs
/// (most need a document, `document.cookie`, frames, or a server), reported as not run yet with
/// its subtests counted, so the "wpt cookies" row measures the whole suite.
@Suite struct WPTNotRunYetTests {
  static let directory = "cookies"
  static let row = "wpt cookies"

  /// The upstream test files whose cases are ported by hand and run, or run whole here.
  static let filesRun: Set<String> = [
    "cookies/attributes/attributes-ctl.sub.html",
    "cookies/attributes/domain.sub.html",
    "cookies/attributes/expires.html",
    "cookies/attributes/httponly-overwrite.https.window.js",
    "cookies/attributes/invalid.html",
    "cookies/attributes/max-age.html",
    "cookies/attributes/path-redirect.html",
    "cookies/attributes/path.html",
    "cookies/attributes/secure-non-secure.html",
    "cookies/attributes/secure.https.html",
    "cookies/domain/domain-attribute-host-with-and-without-leading-period.sub.https.html",
    "cookies/domain/domain-attribute-host-with-leading-period.sub.https.html",
    "cookies/domain/domain-attribute-idn-host.sub.https.html",
    "cookies/domain/domain-attribute-matches-host.sub.https.html",
    "cookies/domain/domain-attribute-missing.sub.html",
    "cookies/encoding/charset.html",
    "cookies/name/name-ctl.html",
    "cookies/name/name.html",
    "cookies/ordering/ordering.sub.html",
    "cookies/path/default.html",
    "cookies/path/match-percent-encoded.https.window.js",
    "cookies/path/match-segment-boundaries.https.window.js",
    "cookies/path/match.html",
    "cookies/path/non-ascii-path-attribute.https.window.js",
    "cookies/prefix/__Host-Http.https.html",
    "cookies/prefix/__Http.https.html",
    "cookies/prefix/__host.document-cookie.html",
    "cookies/prefix/__host.document-cookie.https.html",
    "cookies/prefix/__host.explicit-path.https.window.js",
    "cookies/prefix/__host.header.html",
    "cookies/prefix/__host.header.https.html",
    "cookies/prefix/__secure.document-cookie.html",
    "cookies/prefix/__secure.document-cookie.https.html",
    "cookies/prefix/__secure.header.html",
    "cookies/prefix/__secure.header.https.html",
    "cookies/prefix/document-cookie.non-secure.html",
    "cookies/samesite-none-secure/cookies-without-samesite-must-be-secure.https.html",
    "cookies/samesite/get_all_cookies-default-samesite.html",
    "cookies/samesite/get_named_cookie-default-samesite.html",
    "cookies/samesite/multiple-samesite-attributes.https.html",
    "cookies/secure/set-from-dom.https.sub.html",
    "cookies/secure/set-from-dom.sub.html",
    "cookies/secure/set-from-http.https.sub.html",
    "cookies/secure/set-from-http.sub.html",
    "cookies/set-and-delete-document-cookie.window.js",
    "cookies/size/attributes.www.sub.html",
    "cookies/size/name-and-value.html",
    "cookies/value/value-ctl.html",
    "cookies/value/value-overwrite.https.window.js",
    "cookies/value/value.html",
  ]

  /// The upstream test files Fetch runs whole against wptserve and reports in this row
  /// (`WPTCookiePageTests`): they need popups, redirects, and a request's same-site status.
  static let filesRunElsewhere: Set<String> = [
    "cookies/origin-bound-cookies/port-bound-cookies.html",
    "cookies/origin-bound-cookies/scheme-bound-cookies.https.html",
    "cookies/partitioned-cookies/partitioned-cookies-a-b-a-embed.tentative.https.html",
    "cookies/partitioned-cookies/partitioned-cookies-cross-site-subresource-to-same-site-redirect.tentative.https.html",
    "cookies/partitioned-cookies/partitioned-cookies-parallel-iframes.embed.tentative.https.html",
    "cookies/partitioned-cookies/partitioned-cookies-same-site-subresource-to-cross-site-redirect.tentative.https.html",
    "cookies/partitioned-cookies/partitioned-cookies-samesite-attribute.https.html",
    "cookies/partitioned-cookies/partitioned-cookies-top-level-redirect.tentative.https.html",
    "cookies/partitioned-cookies/partitioned-cookies.tentative.https.html",
    "cookies/samesite/about-blank-nested.https.html",
    "cookies/samesite/about-blank-subresource.https.html",
    "cookies/samesite/about-blank-toplevel.https.html",
    "cookies/samesite/fetch.https.html",
    "cookies/samesite/form-get-blank-reload.https.html",
    "cookies/samesite/form-get-blank.https.html",
    "cookies/samesite/form-post-blank-reload.https.html",
    "cookies/samesite/form-post-blank.https.html",
    "cookies/samesite/iframe-reload.https.html",
    "cookies/samesite/iframe.document.https.html",
    "cookies/samesite/iframe.https.html",
    "cookies/samesite/img.https.html",
    "cookies/samesite/sandbox-allow-same-site-none-cookies-value.tentative.https.html",
    "cookies/samesite/sandbox-iframe-nested.https.html",
    "cookies/samesite/sandbox-iframe-subresource.https.html",
    "cookies/samesite/setcookie-lax.https.html",
    "cookies/samesite/setcookie-navigation.https.html",
    "cookies/samesite/window-open-reload.https.html",
    "cookies/samesite/window-open.https.html",
    "cookies/schemeful-same-site/schemeful-iframe-subresource.tentative.html",
    "cookies/schemeful-same-site/schemeful-navigation.tentative.html",
    "cookies/schemeful-same-site/schemeful-subresource.tentative.html",
    "cookies/schemeful-same-site/schemeful-websockets.sub.tentative.html",
    "cookies/third-party-cookies/third-party-cookie-heuristics.tentative.https.html",
    "cookies/third-party-cookies/third-party-cookies.tentative.https.html",
  ]

  static let suiteFolder = Suite.url("wpt")

  /// The folders `script/bootstrap` fetches: scripts are read only from these, so that the
  /// counts do not depend on what other packages fetched into the shared cache.
  static let fetchedFolders = [
    "cookies", "cookiestore", "interfaces", "resources",
    "service-workers/service-worker/resources", "storage-access-api",
  ]

  static func testFiles() throws -> [WPTTestFile] {
    try WPTTestDirectory(path: directory, suiteFolder: suiteFolder, fetchedFolders: fetchedFolders)
      .testFiles()
  }

  /// The subtests upstream has in a file, counted by running it in JavaScriptCore. A file the
  /// counter finds no subtest in still holds one test; a count that is only a lower bound
  /// still keeps the row from being complete.
  static func upstreamTotal(of path: String) throws -> Int {
    let file = WPTTestFile(path: path, suiteFolder: suiteFolder, fetchedFolders: fetchedFolders)
    let count = try WPTSubtestCounter().count(file)
    return max(1, count.count)
  }

  /// Checks the outcomes of a ported file's cases against its ratchet and reports them against
  /// the file's upstream total.
  static func check(
    _ outcomes: [Outcome], upstreamFile: String, sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    try Ratchet(
      name: row, suite: "wpt", path: upstreamFile,
      upstreamTotal: try upstreamTotal(of: upstreamFile)
    ).check(outcomes, sourceLocation: sourceLocation)
  }

  /// Every file run is a test file upstream lists.
  @Test func everyFileRunIsUpstream() throws {
    let upstream = Set(try Self.testFiles().map(\.path))

    #expect(Self.filesRun.subtracting(upstream).sorted() == [])
    #expect(Self.filesRunElsewhere.subtracting(upstream).sorted() == [])
  }

  @Test func reportsEveryFileNotRunYet() throws {
    let filesRun = Self.filesRun.union(Self.filesRunElsewhere)
    let paths = try Self.testFiles().map(\.path).filter { !filesRun.contains($0) }

    #expect(!paths.isEmpty)
    for path in paths {
      try Ratchet(
        name: Self.row, suite: "wpt", path: path, upstreamTotal: try Self.upstreamTotal(of: path)
      ).check([])
    }
  }
}
