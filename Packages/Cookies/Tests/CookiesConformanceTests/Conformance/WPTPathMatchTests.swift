import Cookies
import Foundation
import Testing
import WebURL

@testable import CookiesTestSupport

/// Ported from web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`:
/// `cookies/path/match.html`. Each path in its table is set from
/// `/cookies/resources/echo-cookie.html`, first through `document.cookie`
/// (`<name>=1; Path=<path>;`), then through `Set-Cookie` from a credentialed `fetch` of
/// `/cookies/resources/set-cookie.py` (`<name>=1; Path=<path>; Expires=09 Jun <next year>
/// 10:18:14 GMT`), and the cookie must (or must not) show in that page's `document.cookie`.
struct WPTPathMatchTests {
  private static let origin = "http://web-platform.test"
  private static let echoCookie = "/cookies/resources/echo-cookie.html"

  private struct PathCase {
    var name: String
    var path: String
    var matches = true
  }

  /// The file's `tests`.
  private static let paths = [
    PathCase(name: "match-slash", path: "/"),
    PathCase(name: "match-page", path: "match.html"),
    PathCase(name: "match-prefix", path: "cookies"),
    PathCase(name: "match-slash-prefix", path: "/cookies"),
    PathCase(name: "match-slash-prefix-slash", path: "/cookies/"),
    PathCase(name: "match-exact-page", path: "/cookies/resources/echo-cookie.html"),
    PathCase(name: "no-match", path: "/cook", matches: false),
    PathCase(name: "no-match-subpath", path: "/w/", matches: false),
  ]

  @Test func match() async throws {
    var outcomes: [Outcome] = []
    for isHeader in [false, true] {
      let api = isHeader ? "`Set-Cookie`" : "`document.cookie`"
      for testCase in Self.paths {
        let action = testCase.matches ? "sets cookie with path" : "DOES NOT set cookie for path"
        let isSet = try await run(
          name: (isHeader ? "header-" : "dom-") + testCase.name, path: testCase.path,
          isHeader: isHeader)
        outcomes.append(
          Outcome(
            name: "\(api) on \(Self.echoCookie) \(action): \(testCase.path)",
            passed: isSet == testCase.matches))
      }
    }
    let upstreamFile = "cookies/path/match.html"
    try Ratchet(
      name: WPTNotRunYetTests.row, suite: "wpt", path: upstreamFile,
      upstreamTotal: try WPTNotRunYetTests.upstreamTotal(of: upstreamFile)
    ).check(outcomes)
  }

  /// Whether `document.cookie` in `echo-cookie.html` has `<name>=1` after the cookie is set.
  private func run(name: String, path: String, isHeader: Bool) async throws -> Bool {
    let clock = ManualClock()
    let store = InMemoryCookieStore(clock: clock)
    let page = CookieRequest(
      url: WebURL(Self.origin + Self.echoCookie)!, sameSiteStatus: .sameSite, api: .nonHTTP)
    if isHeader {
      var calendar = Calendar(identifier: .gregorian)
      calendar.timeZone = .gmt
      let year = calendar.component(.year, from: clock.now()) + 1
      let setURL = WebURL("\(Self.origin)/cookies/resources/set-cookie.py?name=\(name)")!
      try await store.receive(
        setCookie: "\(name)=1; Path=\(path); Expires=09 Jun \(year) 10:18:14 GMT",
        for: CookieRequest(url: setURL, sameSiteStatus: .sameSite))
    } else {
      try await store.receive(setCookie: "\(name)=1; Path=\(path);", for: page)
    }
    return try await store.cookieString(for: page).contains("\(name)=1")
  }
}
