import Foundation
import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// web-platform-tests' `fetch/metadata/` files that only call `fetch()`, ported from their
/// scripts at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78: `fetch.https.sub.any.js`,
/// `trailing-dot.https.sub.any.js`, and `fetch-preflight.https.sub.any.js`, from a page on
/// `https://web-platform.test:8443`. Each `promise_test` adds four `test`s, one per header, as
/// `validate_expectations_custom_url` does. The server side is `WPTEchoAsJSON`.
@Suite struct WPTFetchMetadataTests {
  static let echo = ":8443/fetch/metadata/resources/echo-as-json.py"
  static let host = "https://web-platform.test"
  static let sameSiteHost = "https://www.web-platform.test"
  static let crossSiteHost = "https://www.not-web-platform.test"

  /// One `promise_test`: a fetch of `url` and the four headers it should have sent.
  struct Case {
    let tag: String
    let url: String
    var mode: RequestMode = .cors
    var headers: [(String, String)] = []
    let site: String
    var expectedMode = "cors"
  }

  /// The `promise_test` and its four `test`s.
  static func outcomes(_ cases: [Case], page name: String) async throws
    -> [(name: String, passed: Bool)]
  {
    let page = WPTPage("/fetch/metadata/" + name, origin: host + ":8443")
    var outcomes: [(name: String, passed: Bool)] = []
    for testCase in cases {
      var request = try #require(page.request(testCase.url, mode: testCase.mode))
      for (name, value) in testCase.headers { request.headerList.append(name: name, value: value) }
      let response = await page.fetch(request)
      let body = (try? await response.body?.allBytes()) ?? []
      let echoed = (try? JSONSerialization.jsonObject(with: Data(body))) as? [String: String]
      outcomes.append((testCase.tag, echoed != nil))
      let expected = [
        ("dest", "empty"), ("mode", testCase.expectedMode), ("site", testCase.site), ("user", ""),
      ]
      for (key, value) in expected {
        outcomes.append(("\(testCase.tag): sec-fetch-\(key)", echoed?[key] == value))
      }
    }
    return outcomes
  }

  /// `fetch.https.sub.any.js`.
  @Test func fetchFile() async throws {
    let cases = [
      Case(tag: "Same-origin fetch", url: Self.host + Self.echo, site: "same-origin"),
      Case(tag: "Same-site fetch", url: Self.sameSiteHost + Self.echo, site: "same-site"),
      Case(tag: "Cross-site fetch", url: Self.crossSiteHost + Self.echo, site: "cross-site"),
      Case(
        tag: "Same-origin mode", url: Self.host + Self.echo, mode: .sameOrigin,
        site: "same-origin", expectedMode: "same-origin"),
      Case(tag: "CORS mode", url: Self.host + Self.echo, site: "same-origin"),
      Case(
        tag: "no-CORS mode", url: Self.host + Self.echo, mode: .noCORS, site: "same-origin",
        expectedMode: "no-cors"),
    ]
    let outcomes = try await Self.outcomes(cases, page: "fetch.https.sub.any.html")
    try Ratchet(upstreamPath: "wpt/fetch/metadata/fetch.https.sub.any.js").check(outcomes)
  }

  /// `trailing-dot.https.sub.any.js`: a host spelled with a trailing dot is another site.
  @Test func trailingDot() async throws {
    let echo = "." + Self.echo
    let cases = [
      Case(
        tag: "Fetching a resource from the same origin, but spelled with a trailing dot.",
        url: Self.host + echo, site: "cross-site"),
      Case(
        tag: "Fetching a resource from the same site, but spelled with a trailing dot.",
        url: Self.sameSiteHost + echo, site: "cross-site"),
      Case(
        tag: "Fetching a resource from a cross-site host, spelled with a trailing dot.",
        url: Self.crossSiteHost + echo, site: "cross-site"),
    ]
    let outcomes = try await Self.outcomes(cases, page: "trailing-dot.https.sub.any.html")
    try Ratchet(upstreamPath: "wpt/fetch/metadata/trailing-dot.https.sub.any.js").check(outcomes)
  }

  /// `fetch-preflight.https.sub.any.js`: the preflight carries `Sec-Fetch-Mode: cors` too.
  @Test func fetchPreflight() async throws {
    let header = [("x-test", "testing")]
    let cases = [
      Case(
        tag: "Same-site fetch with preflight", url: Self.sameSiteHost + Self.echo,
        headers: header, site: "same-site"),
      Case(
        tag: "Cross-site fetch with preflight", url: Self.crossSiteHost + Self.echo,
        headers: header, site: "cross-site"),
    ]
    let outcomes = try await Self.outcomes(cases, page: "fetch-preflight.https.sub.any.html")
    try Ratchet(upstreamPath: "wpt/fetch/metadata/fetch-preflight.https.sub.any.js")
      .check(outcomes)
  }
}
