import Foundation
import Testing
import WebURL

@testable import Fetch

/// web-platform-tests' `fetch/api/cors/cors-origin.any.js` and `cors-redirect.any.js`, ported
/// from their scripts at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78: whether the origin a
/// server allows must be the request's, and the `Origin` a CORS request carries across
/// redirects. What `preflight.py` echoes as `x-origin` is read from the last request
/// `FixtureNetwork` received.
@Suite struct WPTCORSOriginTests {
  static let directory = WPTCORSTests.directory
  static let resources = WPTCORSTests.resources

  /// `cors-origin.any.js`, in upstream's order.
  @Test func corsOrigin() async throws {
    let origin = WPTPage.origin
    let remote = WPTPage.remoteOrigin
    let targets = [
      NoPreflightCase("Cross domain different subdomain", remote),
      NoPreflightCase("Same domain different port", WPTCORSTests.originWithDifferentPort),
      NoPreflightCase("Cross domain different port", WPTCORSTests.remoteOriginWithDifferentPort),
      NoPreflightCase("Cross domain different protocol", WPTCORSTests.httpsRemoteOrigin),
      NoPreflightCase("Same domain different protocol different port", WPTCORSTests.httpsOrigin),
      NoPreflightCase("Cross domain [POST]", remote, "POST"),
      NoPreflightCase("Cross domain [HEAD]", remote, "HEAD"),
      NoPreflightCase("CORS preflight [PUT]", remote, "PUT"),
    ]
    var outcomes: [(name: String, passed: Bool)] = []
    for target in targets {
      let (description, baseURL, method) = (target.description, target.baseURL, target.method)
      outcomes.append(
        (
          "\(description) [origin OK]",
          try await Self.run(baseURL: baseURL, method: method, allowed: origin, shouldPass: true)
        ))
      outcomes.append(
        (
          "\(description) [origin KO]",
          try await Self.run(baseURL: baseURL, method: method, allowed: baseURL, shouldPass: false)
        ))
    }
    outcomes.append(
      (
        "Allowed origin: \"\" [origin KO]",
        try await Self.run(baseURL: remote, method: "GET", allowed: "", shouldPass: false)
      ))
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-origin.any.js").check(outcomes)
  }

  /// `corsOrigin(...)`: fetches `preflight.py` on `baseURL`, which allows `allowed`, in "cors"
  /// mode.
  static func run(
    baseURL: String,
    method: String,
    allowed: String,
    shouldPass: Bool
  ) async throws -> Bool {
    let page = WPTPage(directory + "cors-origin.any.html")
    let encoded = allowed.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? allowed
    let query = "?token=0&max_age=0&origin=\(encoded)&allow_methods=\(method)"
    let url = baseURL + resources + "preflight.py" + query
    var request = try #require(page.request(url))
    request.method = Method(method)
    let response = await page.fetch(request)
    return shouldPass ? response.status == 200 : response.isNetworkError
  }

  /// `cors-redirect.any.js`: a CORS request redirected between origins, with the `Origin`
  /// the last request carries.
  @Test func corsRedirect() async throws {
    let redirectPath = Self.resources + "redirect.py"
    let preflightPath = Self.resources + "preflight.py"
    let localRedirect = WPTPage.origin + redirectPath
    let remoteRedirect = WPTPage.remoteOrigin + redirectPath
    let localLocation = WPTPage.origin + preflightPath
    let remoteLocation = WPTPage.remoteOrigin + preflightPath
    let remoteLocation2 = WPTCORSTests.originWithDifferentPort + preflightPath
    var outcomes: [(name: String, passed: Bool)] = []
    for status in [301, 302, 303, 307, 308] {
      let cases = [
        OriginScenario("cors to same cors", remoteRedirect, remoteLocation, WPTPage.origin),
        OriginScenario("cors to another cors", remoteRedirect, remoteLocation2, "null"),
        OriginScenario("same origin to cors", localRedirect, remoteLocation, WPTPage.origin),
        OriginScenario("cors to same origin", remoteRedirect, localLocation, "null"),
      ]
      for scenario in cases {
        let passed = try await Self.runRedirect(
          redirect: scenario.from, location: scenario.location, status: status,
          expectedOrigin: scenario.origin ?? "")
        outcomes.append(("Redirect \(status): \(scenario.description)", passed))
      }
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-redirect.any.js").check(outcomes)
  }

  /// `corsRedirect(...)`.
  static func runRedirect(
    redirect: String,
    location: String,
    status: Int,
    expectedOrigin: String
  ) async throws -> Bool {
    let page = WPTPage(directory + "cors-redirect.any.html")
    let encoded = location.addingPercentEncoding(withAllowedCharacters: .alphanumerics)
    let url =
      redirect + "?token=0&max_age=0&redirect_status=\(status)&location=" + (encoded ?? location)
    var request = try #require(page.request(url))
    request.redirectMode = .follow
    let response = await page.fetch(request)
    let madePreflight = page.network.requests.contains { $0.method == Method("OPTIONS") }
    let last = page.network.requests.last
    return response.status == 200 && !madePreflight
      && last?.currentURL.path.serialized.hasSuffix("/preflight.py") == true
      && last?.headerList.get("Origin") == expectedOrigin
  }
}
