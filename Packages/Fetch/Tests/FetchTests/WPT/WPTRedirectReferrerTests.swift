import Foundation
import Testing
import WebURL

@testable import Fetch

/// web-platform-tests' `fetch/api/redirect/redirect-referrer.any.js` and
/// `redirect-referrer-override.any.js`, ported from their scripts at commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78: the `Referer` a request carries after a redirect
/// whose response sets `Referrer-Policy`, for each policy the request starts with. What
/// `inspect-headers.py` would echo is read from the last request `FixtureNetwork` received.
@Suite struct WPTRedirectReferrerTests {
  static let origin = WPTPage.origin + "/"
  static let inspect = "/fetch/api/redirect/../resources/inspect-headers.py"
  static let sameOriginLocation = WPTPage.origin + inspect + "?headers=referer"
  static let crossOriginLocation = WPTPage.remoteOrigin + inspect + "?cors&headers=referer"

  /// `redirect-referrer.any.js`: one policy from the request and none from the redirect, or
  /// the other way round.
  @Test func redirectReferrer() async throws {
    let page = "/fetch/api/redirect/redirect-referrer.any.html"
    let pageURL = WPTPage.origin + page
    var outcomes: [(name: String, passed: Bool)] = []
    for (scenario, location) in [
      ("Same origin", Self.sameOriginLocation), ("Cross origin", Self.crossOriginLocation),
    ] {
      let isCrossOrigin = scenario == "Cross origin"
      for initPolicy in ["", "redirect"] {
        for policy in Self.upstreamOrder {
          let expected = Self.expected(policy, isCrossOrigin: isCrossOrigin, pageURL: pageURL)
          let (requestPolicy, redirectPolicy) = initPolicy.isEmpty ? ("", policy) : (policy, "")
          let name =
            initPolicy.isEmpty
            ? "\(scenario) redirection, empty init, \(policy) redirect header "
            : "\(scenario) redirection, empty redirect header, \(policy) init "
          let passed = try await Self.run(
            page: page, location: location, requestPolicy: requestPolicy,
            redirectPolicy: redirectPolicy, expected: expected)
          outcomes.append((name, passed))
        }
      }
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/redirect/redirect-referrer.any.js").check(outcomes)
  }

  /// The order `redirect-referrer.any.js` lists the policies in.
  static let upstreamOrder = [
    "unsafe-url", "no-referrer-when-downgrade", "same-origin", "origin",
    "origin-when-cross-origin", "no-referrer", "strict-origin", "strict-origin-when-cross-origin",
  ]

  /// `redirect-referrer.any.js`'s expectations, from a page served over `http`.
  static func expected(_ policy: String, isCrossOrigin: Bool, pageURL: String) -> String? {
    switch policy {
    case "no-referrer": nil
    case "origin", "strict-origin": origin
    case "same-origin": isCrossOrigin ? nil : pageURL
    case "origin-when-cross-origin", "strict-origin-when-cross-origin":
      isCrossOrigin ? origin : pageURL
    default: pageURL
    }
  }

  /// `redirect-referrer-override.any.js`: every policy from the request with every policy from
  /// the redirect.
  @Test func redirectReferrerOverride() async throws {
    let page = "/fetch/api/redirect/redirect-referrer-override.any.html"
    let pageURL = WPTPage.origin + page
    var outcomes: [(name: String, passed: Bool)] = []
    for initPolicy in Self.overrideOrder {
      for redirectPolicy in Self.overrideOrder {
        for (scenario, location) in [
          ("Same origin", Self.sameOriginLocation), ("Cross origin", Self.crossOriginLocation),
        ] {
          let expected = Self.overrideExpectation(
            initPolicy: initPolicy, redirectPolicy: redirectPolicy,
            isCrossOrigin: scenario == "Cross origin", pageURL: pageURL)
          let name =
            "\(scenario) redirection, \(initPolicy) init, \(redirectPolicy) redirect header "
          let passed = try await Self.run(
            page: page, location: location, requestPolicy: initPolicy,
            redirectPolicy: redirectPolicy, expected: expected)
          outcomes.append((name, passed))
        }
      }
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/redirect/redirect-referrer-override.any.js")
      .check(outcomes)
  }

  /// The order of `redirect-referrer-override.any.js`'s `expectations` object.
  static let overrideOrder = [
    "no-referrer", "no-referrer-when-downgrade", "origin", "origin-when-cross-origin",
    "same-origin", "strict-origin", "strict-origin-when-cross-origin", "unsafe-url",
  ]

  /// `getExpectation(...)`: the request's policy judged as same-origin and the redirect's as
  /// the redirect's target is; omitted if either omits, the origin if either sends only that.
  static func overrideExpectation(
    initPolicy: String,
    redirectPolicy: String,
    isCrossOrigin: Bool,
    pageURL: String
  ) -> String? {
    let outcomes = [
      expected(initPolicy, isCrossOrigin: false, pageURL: pageURL),
      expected(redirectPolicy, isCrossOrigin: isCrossOrigin, pageURL: pageURL),
    ]
    if outcomes.contains(nil) { return nil }
    if outcomes.contains(origin) { return origin }
    return pageURL
  }

  /// `testReferrerAfterRedirection(...)`: fetches `redirect.py` with `location`, following
  /// redirects, and checks that `inspect-headers.py` answered 200 to a request with
  /// `expected` as its `Referer`.
  static func run(
    page path: String,
    location: String,
    requestPolicy: String,
    redirectPolicy: String,
    expected: String?
  ) async throws -> Bool {
    let page = WPTPage(path)
    let encoded = location.addingPercentEncoding(withAllowedCharacters: .alphanumerics)
    var url = "../resources/redirect.py?location=" + (encoded ?? location)
    if !redirectPolicy.isEmpty { url += "&redirect_referrerpolicy=" + redirectPolicy }
    var request = try #require(page.request(url))
    request.redirectMode = .follow
    request.referrerPolicy = try #require(ReferrerPolicy(rawValue: requestPolicy))
    let response = await page.fetch(request)
    let last = page.network.requests.last
    let reachedInspect = last?.currentURL.path.serialized.hasSuffix("/inspect-headers.py") == true
    return response.status == 200 && reachedInspect
      && last?.headerList.get("Referer") == expected
  }
}
