import Foundation
import Testing
import WPTPageFetching

@testable import Fetch

/// web-platform-tests' `fetch/metadata/` files that only call `fetch()`, ported from their
/// scripts at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78: `fetch.https.sub.any.js`,
/// `trailing-dot.https.sub.any.js`, and `fetch-preflight.https.sub.any.js`, from a page on
/// `https://web-platform.test`. Each `promise_test` adds four `test`s, one per header, as
/// `validate_expectations_custom_url` does. The server side is wptserve's `echo-as-json.py`.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTFetchMetadataTests {
  /// Where a test sends its request: the page's host, another of its site, or another site's.
  enum Host {
    case page, sameSite, crossSite
  }

  /// One `promise_test`: a fetch from `host` and the four headers it should have sent.
  struct Case {
    let tag: String
    let host: Host
    /// Whether the host is spelled with a trailing dot, which makes it another site.
    var hasTrailingDot = false
    var mode: RequestMode = .cors
    var headers: [(String, String)] = []
    let site: String
    var expectedMode = "cors"
  }

  /// The `promise_test` and its four `test`s.
  static func outcomes(_ cases: [Case], page name: String) async throws
    -> [(name: String, passed: Bool)]
  {
    let server = try #require(WPTServer.current)
    let page = try WPTPage("/fetch/metadata/" + name, server: server, scheme: "https")
    var outcomes: [(name: String, passed: Bool)] = []
    for testCase in cases {
      var request = try #require(
        page.request(try url(testCase, server: server), mode: testCase.mode))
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

  /// `echo-as-json.py` on the case's host.
  static func url(_ testCase: Case, server: WPTServer) throws -> String {
    let (subdomain, host): (String?, String) =
      switch testCase.host {
      case .crossSite: ("www", try #require(server.alternateHosts["alt"]))
      case .page: (nil, server.browserHost)
      case .sameSite: ("www", server.browserHost)
      }
    return try server.url(
      "https", subdomain: subdomain, host: host + (testCase.hasTrailingDot ? "." : ""),
      path: "/fetch/metadata/resources/echo-as-json.py"
    ).serialized
  }

  /// `fetch.https.sub.any.js`.
  @Test func fetchFile() async throws {
    let cases = [
      Case(tag: "Same-origin fetch", host: .page, site: "same-origin"),
      Case(tag: "Same-site fetch", host: .sameSite, site: "same-site"),
      Case(tag: "Cross-site fetch", host: .crossSite, site: "cross-site"),
      Case(
        tag: "Same-origin mode", host: .page, mode: .sameOrigin,
        site: "same-origin", expectedMode: "same-origin"),
      Case(tag: "CORS mode", host: .page, site: "same-origin"),
      Case(
        tag: "no-CORS mode", host: .page, mode: .noCORS, site: "same-origin",
        expectedMode: "no-cors"),
    ]
    let outcomes = try await Self.outcomes(cases, page: "fetch.https.sub.any.html")
    try Ratchet(upstreamPath: "wpt/fetch/metadata/fetch.https.sub.any.js").check(outcomes)
  }

  /// `trailing-dot.https.sub.any.js`: a host spelled with a trailing dot is another site.
  @Test func trailingDot() async throws {
    let cases = [
      Case(
        tag: "Fetching a resource from the same origin, but spelled with a trailing dot.",
        host: .page, hasTrailingDot: true, site: "cross-site"),
      Case(
        tag: "Fetching a resource from the same site, but spelled with a trailing dot.",
        host: .sameSite, hasTrailingDot: true, site: "cross-site"),
      Case(
        tag: "Fetching a resource from a cross-site host, spelled with a trailing dot.",
        host: .crossSite, hasTrailingDot: true, site: "cross-site"),
    ]
    let outcomes = try await Self.outcomes(cases, page: "trailing-dot.https.sub.any.html")
    try Ratchet(upstreamPath: "wpt/fetch/metadata/trailing-dot.https.sub.any.js").check(outcomes)
  }

  /// `fetch-preflight.https.sub.any.js`: the preflight carries `Sec-Fetch-Mode: cors` too.
  @Test func fetchPreflight() async throws {
    let header = [("x-test", "testing")]
    let cases = [
      Case(
        tag: "Same-site fetch with preflight", host: .sameSite,
        headers: header, site: "same-site"),
      Case(
        tag: "Cross-site fetch with preflight", host: .crossSite,
        headers: header, site: "cross-site"),
    ]
    let outcomes = try await Self.outcomes(cases, page: "fetch-preflight.https.sub.any.html")
    try Ratchet(upstreamPath: "wpt/fetch/metadata/fetch-preflight.https.sub.any.js")
      .check(outcomes)
  }
}
