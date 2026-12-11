import Foundation
import Testing
import WebURL

@testable import Fetch

/// web-platform-tests' `fetch/api/redirect/redirect-origin.any.js` and
/// `redirect-back-to-original-origin.any.js`, ported from their scripts at commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78: the `Origin` a request carries after redirects
/// between origins, and the type of a response redirected away and back. What
/// `inspect-headers.py` would echo is read from the last request `FixtureNetwork` received.
@Suite struct WPTRedirectOriginTests {
  static let directory = "/fetch/api/redirect/"
  static let fromURL = "../resources/redirect.py"
  static let corsFromURL = WPTPage.remoteOrigin + directory + fromURL
  static let toURL = WPTPage.origin + directory + "../resources/inspect-headers.py?headers=origin"
  static let corsToURL =
    WPTPage.remoteOrigin + directory + "../resources/inspect-headers.py?cors&headers=origin"

  /// `redirect-origin.any.js`, in upstream's order.
  @Test func redirectOrigin() async throws {
    let scenarios = [
      OriginScenario("Same origin to same origin", Self.fromURL, Self.toURL, nil),
      OriginScenario("Same origin to other origin", Self.fromURL, Self.corsToURL, WPTPage.origin),
      OriginScenario(
        "Other origin to other origin", Self.corsFromURL, Self.corsToURL, WPTPage.origin),
      OriginScenario("Other origin to same origin", Self.corsFromURL, Self.toURL + "&cors", "null"),
    ]
    var outcomes: [(name: String, passed: Bool)] = []
    for status in [301, 302, 303, 307, 308] {
      for method in ["GET", "POST"] {
        for scenario in scenarios {
          let passed = try await Self.run(
            method: method, from: scenario.from, to: scenario.location, status: status,
            expectedOrigin: scenario.origin)
          outcomes.append(("[\(method)] Redirect \(status) \(scenario.description)", passed))
        }
      }
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/redirect/redirect-origin.any.js").check(outcomes)
  }

  /// `testOriginAfterRedirection(...)`: fetches `from` in "cors" mode, following its redirect
  /// to `to`, and checks that `inspect-headers.py` answered 200 to a request whose `Origin` is
  /// `expectedOrigin`.
  static func run(
    method: String,
    from: String,
    to location: String,
    status: Int,
    expectedOrigin: String?
  ) async throws -> Bool {
    let page = WPTPage(directory + "redirect-origin.any.html")
    let encoded = location.addingPercentEncoding(withAllowedCharacters: .alphanumerics)
    let url = from + "?max_age=0&redirect_status=\(status)&location=" + (encoded ?? location)
    var request = try #require(page.request(url))
    request.method = Method(method)
    request.redirectMode = .follow
    let response = await page.fetch(request)
    let last = page.network.requests.last
    let reachedInspect = last?.currentURL.path.serialized.hasSuffix("/inspect-headers.py") == true
    return response.status == 200 && reachedInspect
      && last?.headerList.get("Origin") == expectedOrigin
  }

  /// `redirect-back-to-original-origin.any.js`: a request redirected to another origin and
  /// back is opaque in "no-cors" mode and CORS in "cors" mode.
  @Test func redirectBackToOriginalOrigin() async throws {
    let page = WPTPage(Self.directory + "redirect-back-to-original-origin.any.html")
    let destination = WPTPage.origin + "/fetch/api/resources/cors-top.txt"
    let encoded = destination.addingPercentEncoding(withAllowedCharacters: .alphanumerics)
    let redirect =
      WPTPage.remoteOrigin + "/fetch/api/resources/redirect.py?redirect_status=303&location="
      + (encoded ?? destination)
    var outcomes: [(name: String, passed: Bool)] = []
    for (mode, type) in [(RequestMode.noCORS, ResponseType.opaque), (.cors, .cors)] {
      let response = await page.fetch(try #require(page.request(redirect, mode: mode)))
      let name = "original => remote => original with mode: \"\(mode.rawValue)\""
      outcomes.append((name, response.type == type))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/redirect/redirect-back-to-original-origin.any.js")
      .check(outcomes)
  }
}

/// One scenario of `redirect-origin.any.js`: where the redirect is fetched from, where it
/// points, and the `Origin` the second request should carry.
struct OriginScenario {
  var description: String
  var from: String
  var location: String
  var origin: String?

  init(_ description: String, _ from: String, _ location: String, _ origin: String?) {
    self.description = description
    self.from = from
    self.location = location
    self.origin = origin
  }
}
