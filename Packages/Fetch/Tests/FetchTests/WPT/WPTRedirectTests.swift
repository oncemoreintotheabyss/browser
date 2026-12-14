import Foundation
import Testing
import WebURL

@testable import Fetch

/// web-platform-tests' `fetch/api/redirect/` tests, ported from their scripts at commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78. Each test keeps upstream's name; the server side
/// is `WPTRedirect` (a port of `redirect.py`) and fixture files, and what the tests read from
/// the echoing server is read from the requests `FixtureNetwork` received.
@Suite struct WPTRedirectTests {
  static let resources = "/fetch/api/resources/"

  /// `redirect-schemes.any.js` and `redirect-to-dataurl.any.js`: a redirect to anything but
  /// HTTP(S) is a network error.
  @Test func redirectSchemes() async throws {
    let locations = [
      "mailto:a@a.com", "data:,HI", "facetime:a@a.org", "about:blank", "about:unicorn",
      "blob:djfksfjs",
    ]
    var outcomes: [(name: String, passed: Bool)] = []
    for location in locations {
      let page = WPTPage("/fetch/api/redirect/redirect-schemes.any.html")
      let response = await page.fetch(
        try #require(page.request("../resources/redirect.py?location=" + location)))
      outcomes.append(("../resources/redirect.py?location=" + location, response.isNetworkError))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/redirect/redirect-schemes.any.js").check(outcomes)
  }

  @Test func redirectToDataURL() async throws {
    let modes: [(name: String, mode: RequestMode)] = [
      ("same-origin redirection (cors mode)", .cors),
      ("same-origin redirection (no-cors mode)", .noCORS),
      ("same-origin redirection (same-origin mode)", .sameOrigin),
      ("cross-origin redirection (cors mode)", .cors),
      ("cross-origin redirection (no-cors mode)", .noCORS),
    ]
    var outcomes: [(name: String, passed: Bool)] = []
    for testCase in modes {
      let page = WPTPage("/fetch/api/redirect/redirect-to-dataurl.any.html")
      let origin = testCase.name.hasPrefix("cross") ? WPTPage.remoteOrigin : WPTPage.origin
      let url =
        origin + Self.resources
        + "redirect.py?cors&location=data%3Atext%2Fplain%3Bbase64%2CcmVzcG9uc2UncyBib2R5"
      let response = await page.fetch(try #require(page.request(url, mode: testCase.mode)))
      outcomes.append(("Testing data URL loading after " + testCase.name, response.isNetworkError))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/redirect/redirect-to-dataurl.any.js").check(outcomes)
  }
}
