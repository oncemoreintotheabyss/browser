import Cookies
import Foundation
import Testing
import WebURL

/// Cases ported from web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78` (the commit
/// the repo's other packages pin), from the `httpCookieTest`, `httpRedirectCookieTest`, and
/// `domCookieTest` calls of the files below. Each fixture in `Tests/Fixtures/wpt/cookies/` lists
/// a test's name, its cookie strings, the `document.cookie` it expects, and how it runs; the
/// arrays were evaluated once from the upstream files, with wptserve's host names written out
/// (`web-platform.test`, its `www`, `www1`, and `www2.www` subdomains, and port 8000).
///
/// The test does what `cookies/resources/cookie-test.js` does with a fresh store:
///
/// - `httpCookieTest`: a same-origin `fetch` of `/cookies/resources/cookie.py?set=...` answers
///   with the `Set-Cookie` headers, then `document.cookie` is read in
///   `/cookies/resources/echo-cookie.html` (`defaultPath`, the default) or in the test page.
/// - `httpRedirectCookieTest` (a case with a `location`): the same response redirects to
///   `location`, and `document.cookie` is read in a frame there.
/// - `domCookieTest` (a case with `document`): each string is assigned to `document.cookie` in
///   the test page, which is then read.
///
/// Three upstream files open a child window and run its tests (`fetch_tests_from_window`); their
/// cases come from the child page, run at the child's URL, and count under the upstream file.
struct WPTCookieParsingTests {
  struct Case: Decodable {
    var name: String
    var cookie: [String]
    var expected: String
    var defaultPath: Bool?
    var location: String?
    var document: Bool?
  }

  /// An upstream file and the page its cases run in.
  struct File: Sendable, CustomStringConvertible {
    var upstream: String
    var page: String

    init(_ upstream: String, page: String? = nil, origin: String = "http://web-platform.test") {
      self.upstream = upstream
      self.page = page ?? "\(origin)/\(upstream)"
    }

    var description: String { upstream }
  }

  static let files = [
    File("cookies/attributes/domain.sub.html", page: domainChild),
    File("cookies/attributes/expires.html"),
    File("cookies/attributes/invalid.html"),
    File("cookies/attributes/max-age.html"),
    File("cookies/attributes/path-redirect.html"),
    File("cookies/attributes/path.html"),
    File("cookies/attributes/secure-non-secure.html", page: secureNonSecureChild),
    File("cookies/attributes/secure.https.html", origin: "https://web-platform.test"),
    File("cookies/encoding/charset.html"),
    File("cookies/name/name.html"),
    File("cookies/ordering/ordering.sub.html", page: orderingChild),
    File("cookies/size/attributes.www.sub.html", origin: "http://www.web-platform.test"),
    File("cookies/value/value.html"),
  ]

  static let domainChild =
    "http://www.web-platform.test/cookies/attributes/resources/domain-child.sub.html"
  static let orderingChild =
    "http://www.web-platform.test/cookies/ordering/resources/ordering-child.sub.html"
  static let secureNonSecureChild =
    "http://web-platform.test/cookies/attributes/resources/secure-non-secure-child.html"

  @Test(arguments: files)
  func parsing(file: File) async throws {
    let data = try Data(contentsOf: Suite.fixture("wpt/\(file.upstream).json"))
    let cases = try JSONDecoder().decode([Case].self, from: data)
    var outcomes: [Outcome] = []
    for testCase in cases {
      let actual = try await run(testCase, page: WPTPage(file.page))
      outcomes.append(
        Outcome(name: Suite.escaped(testCase.name), passed: actual == testCase.expected))
    }

    // `value.html`'s two size cases run, and are reported, in `WPTCookieSizeTests`.
    let elsewhere =
      file.upstream == "cookies/value/value.html" ? WPTCookieSizeTests.valueCases.count : 0
    let upstreamTotal = try WPTNotRunYetTests.upstreamTotal(of: file.upstream) - elsewhere
    try Ratchet(
      name: WPTNotRunYetTests.row, suite: "wpt", path: file.upstream, upstreamTotal: upstreamTotal
    ).check(outcomes)
  }

  private func run(_ testCase: Case, page: WPTPage) async throws -> String {
    if testCase.document ?? false {
      for cookie in testCase.cookie {
        try await page.setDocumentCookie(cookie)
      }
      return try await page.documentCookie()
    }

    try await page.receive(testCase.cookie, from: "/cookies/resources/cookie.py?set=")
    if let location = testCase.location {
      return try await page.documentCookie(in: location)
    }
    return try await page.documentCookie(
      in: testCase.defaultPath ?? true ? "/cookies/resources/echo-cookie.html" : nil)
  }
}
