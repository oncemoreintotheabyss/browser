import Foundation
import Testing
import WebURL

@testable import Fetch

/// web-platform-tests' `fetch/api/basic/` files that need only `Fetcher`, ported from their
/// scripts at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78: `mode-same-origin.any.js`,
/// `scheme-about.any.js`, `referrer.any.js`, and `accept-header.any.js`. What
/// `inspect-headers.py` echoes is read from the last request `FixtureNetwork` received.
@Suite struct WPTBasicTests {
  static let directory = "/fetch/api/basic/"
  static let resources = "../resources/"

  /// `mode-same-origin.any.js`: another origin is a network error in "same-origin" mode,
  /// directly or after a redirect.
  @Test func modeSameOrigin() async throws {
    let top = "/fetch/api/resources/top.txt"
    let redirect = Self.directory + Self.resources + "redirect.py?location="
    let urls = [
      (Self.resources + "top.txt", true), (WPTPage.origin + top, true),
      (WPTCORSTests.httpsOrigin + top, false), (WPTPage.remoteOrigin + top, false),
      (redirect + Self.resources + "top.txt", true), (redirect + WPTPage.origin + top, true),
      (redirect + WPTCORSTests.httpsOrigin + top, false),
      (redirect + WPTPage.remoteOrigin + top, false),
    ]
    var outcomes: [(name: String, passed: Bool)] = []
    for (url, shouldPass) in urls {
      let page = WPTPage(Self.directory + "mode-same-origin.any.html")
      let response = await page.fetch(try #require(page.request(url, mode: .sameOrigin)))
      let passed =
        shouldPass ? response.status == 200 && response.type == .basic : response.isNetworkError
      outcomes.append(("Fetch \(url) with same-origin mode", passed))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/mode-same-origin.any.js").check(outcomes)
  }

  /// `scheme-about.any.js`: every `about:` URL is a network error for `fetch()`.
  @Test func schemeAbout() async throws {
    let cases = [
      ("about:blank", "GET"), ("about:blank", "PUT"), ("about:blank", "POST"),
      ("about:invalid.com", "GET"), ("about:config", "GET"), ("about:unicorn", "GET"),
    ]
    var outcomes: [(name: String, passed: Bool)] = []
    let page = WPTPage(Self.directory + "scheme-about.any.html")
    for (url, method) in cases {
      var request = try #require(page.request(url))
      request.method = Method(method)
      let response = await page.fetch(request)
      outcomes.append(("Fetching \(url) with method \(method) is KO", response.isNetworkError))
    }
    var ranged = try #require(page.request("about:blank"))
    ranged.headerList.append(name: "Range", value: "bytes=1-10")
    let response = await page.fetch(ranged)
    outcomes.append(
      ("Fetching about:blank with range header does not affect behavior", response.isNetworkError))
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/scheme-about.any.js").check(outcomes)
  }

  /// `referrer.any.js`: the `Referer` of "origin-when-cross-origin" requests across
  /// redirects, and a referrer with credentials or a fragment stripped.
  @Test func referrer() async throws {
    let fetched = Self.resources + "inspect-headers.py"
    let corsFetched = WPTPage.remoteOrigin + Self.directory + fetched
    let redirect = Self.resources + "redirect.py?location="
    let corsRedirect = WPTPage.remoteOrigin + Self.directory + redirect
    let pageURL = WPTPage.origin + Self.directory + "referrer.any.html"
    let origin = WPTPage.origin + "/"
    let policy = "origin-when-cross-origin policy on a "
    let outcomes = [
      (
        policy + "same-origin URL",
        try await Self.sendsReferrer(fetched, policy: .originWhenCrossOrigin, expected: pageURL)
      ),
      (
        policy + "cross-origin URL",
        try await Self.sendsReferrer(corsFetched, policy: .originWhenCrossOrigin, expected: origin)
      ),
      (
        policy + "cross-origin URL after same-origin redirection",
        try await Self.sendsReferrer(
          redirect + corsFetched, policy: .originWhenCrossOrigin, expected: origin)
      ),
      (
        policy + "same-origin URL after cross-origin redirection",
        try await Self.sendsReferrer(
          corsRedirect + fetched, policy: .originWhenCrossOrigin, expected: origin)
      ),
      (
        "Referrer with credentials should be stripped",
        try await Self.sendsReferrer(
          fetched, referrer: "http://username:password@web-platform.test:8000", expected: origin)
      ),
      (
        "Referrer with fragment ID should be stripped",
        try await Self.sendsReferrer(
          fetched, referrer: WPTPage.origin + "#fragmentIdentifier", expected: origin)
      ),
    ]
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/referrer.any.js").check(outcomes)
  }

  /// `runTest(...)`: whether `inspect-headers.py` answered a basic or CORS 200 to a request
  /// whose `Referer` is `expected`.
  static func sendsReferrer(
    _ url: String,
    policy: ReferrerPolicy = .none,
    referrer: String? = nil,
    expected: String
  ) async throws -> Bool {
    let page = WPTPage(directory + "referrer.any.html")
    let separator = url.contains("?") ? "&" : "?"
    var request = try #require(page.request(url + separator + "headers=referer&cors"))
    request.referrerPolicy = policy
    if let referrer { request.referrer = .url(try #require(WebURL(referrer))) }
    let response = await page.fetch(request)
    let last = page.network.requests.last
    return response.status == 200
      && last?.currentURL.path.serialized.hasSuffix("/inspect-headers.py") == true
      && last?.headerList.get("Referer") == expected
  }

  /// `accept-header.any.js`: `fetch()` sends `Accept: */*` and an `Accept-Language`, unless the
  /// request sets its own.
  @Test func acceptHeader() async throws {
    let prefix = "Request through fetch should have "
    let outcomes = [
      (
        prefix + "'accept' header with value '*/*'",
        try await Self.sends("Accept", set: nil, expected: "*/*")
      ),
      (
        prefix + "'accept' header with value 'custom/*'",
        try await Self.sends("Accept", set: "custom/*", expected: "custom/*")
      ),
      (
        prefix + "a 'accept-language' header",
        try await Self.sends("Accept-Language", set: nil, expected: nil)
      ),
      (
        prefix + "'accept-language' header with value 'bzh'",
        try await Self.sends("Accept-Language", set: "bzh", expected: "bzh")
      ),
    ]
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/accept-header.any.js").check(outcomes)
  }

  /// Whether a `fetch()` of `inspect-headers.py`, with `name` set to `value` if given, got a
  /// basic 200 after sending `name` as `expected` (or with any value, for `nil`).
  static func sends(_ name: String, set value: String?, expected: String?) async throws -> Bool {
    let page = WPTPage(directory + "accept-header.any.html")
    var request = try #require(page.request(resources + "inspect-headers.py?headers=" + name))
    if let value { request.headerList.append(name: name, value: value) }
    let response = await page.fetch(request)
    let sent = page.network.requests.last?.headerList.get(name)
    let isExpected = expected.map { sent == $0 } ?? (sent != nil)
    return response.status == 200 && response.type == .basic && isExpected
  }
}
