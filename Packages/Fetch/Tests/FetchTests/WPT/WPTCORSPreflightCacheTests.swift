import Foundation
import Testing
import WebURL

@testable import Fetch

/// web-platform-tests' `fetch/api/cors/` files on the CORS-preflight cache and on preflights
/// around redirects, ported from their scripts at commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78: `cors-preflight-cache.any.js`,
/// `cors-preflight-cache-tainted.any.js`, `cors-preflight-redirect.any.js`, and
/// `cors-redirect-preflight.any.js`. The server side is `WPTPreflight`, with its stash, and
/// `WPTRedirect`.
@Suite struct WPTCORSPreflightCacheTests {
  static let directory = WPTCORSPreflightTests.directory
  static let resources = WPTCORSPreflightTests.resources
  static let corsURL = WPTCORSPreflightTests.corsURL

  static func request(
    _ page: WPTPage,
    _ url: String,
    method: String = "GET",
    headers: [(String, String)] = []
  ) throws -> Request {
    try WPTCORSPreflightTests.request(page, url, method: method, headers: headers)
  }

  /// The body of a fetch of `preflight.py` with `token` and `parameter`: `clear-stash`,
  /// `options-count`, or `fail-next`.
  static func ask(_ page: WPTPage, _ url: String, token: String, _ parameter: String)
    async throws -> String
  {
    let response = await page.fetch(try request(page, url + "?token=\(token)&\(parameter)"))
    return String(decoding: try await response.body?.allBytes() ?? [], as: UTF8.self)
  }

  /// A `POST` with `x-test-header`: its status and `x-did-preflight`, or `nil` for a network
  /// error.
  static func post(_ page: WPTPage, _ url: String, header: (String, String)) async throws
    -> String?
  {
    let response = await page.fetch(try request(page, url, method: "POST", headers: [header]))
    guard response.status == 200 else { return nil }
    return response.headerList.get("x-did-preflight")
  }

  /// `cors-preflight-cache.any.js`.
  @Test func corsPreflightCache() async throws {
    let page = WPTPage(Self.directory + "cors-preflight-cache.any.html")
    let outcomes = [
      ("CORS preflight cache reuses explicit header entries", try await Self.reuses(page)),
      (
        "CORS preflight cache does not reuse wildcard header entries for Authorization",
        try await Self.doesNotReuseForAuthorization(page)
      ),
      (
        "CORS preflight cache entries are cleared when request has network error",
        try await Self.clearsOnNetworkError(page)
      ),
    ]
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-preflight-cache.any.js").check(outcomes)
  }

  static func cachedURL(_ token: String, allowHeaders: String) -> String {
    corsURL + "?token=\(token)&max_age=12000&allow_methods=POST&allow_headers=\(allowHeaders)"
  }

  static func reuses(_ page: WPTPage) async throws -> Bool {
    let token = UUID().uuidString
    let url = cachedURL(token, allowHeaders: "x-test-header")
    _ = try await ask(page, corsURL, token: token, "clear-stash")
    let first = try await post(page, url, header: ("x-test-header", "test1"))
    let cleared = try await ask(page, corsURL, token: token, "clear-stash")
    let second = try await post(page, url, header: ("x-test-header", "test2"))
    return first == "1" && cleared == "1" && second == "0"
  }

  static func doesNotReuseForAuthorization(_ page: WPTPage) async throws -> Bool {
    let token = UUID().uuidString
    let url = cachedURL(token, allowHeaders: "*")
    _ = try await ask(page, corsURL, token: token, "clear-stash")
    let first = try await post(page, url, header: ("x-test-header", "test1"))
    let cleared = try await ask(page, corsURL, token: token, "clear-stash")
    let authorized = try await post(page, url, header: ("authorization", "test2"))
    let preflighted = try await ask(page, corsURL, token: token, "clear-stash")
    return first == "1" && cleared == "1" && authorized == nil && preflighted == "1"
  }

  static func clearsOnNetworkError(_ page: WPTPage) async throws -> Bool {
    let token = UUID().uuidString
    let url = cachedURL(token, allowHeaders: "x-test-header")
    _ = try await ask(page, corsURL, token: token, "clear-stash")
    let first = try await post(page, url, header: ("x-test-header", "test1"))
    let second = try await post(page, url, header: ("x-test-header", "test2"))
    let firstCount = try await ask(page, corsURL, token: token, "options-count")
    _ = try await ask(page, corsURL, token: token, "fail-next")
    let failed = try await post(page, url, header: ("x-test-header", "test3"))
    let secondCount = try await ask(page, corsURL, token: token, "options-count")
    let fourth = try await post(page, url, header: ("x-test-header", "test4"))
    let thirdCount = try await ask(page, corsURL, token: token, "options-count")
    return first == "1" && second != nil && firstCount == "1" && failed == nil
      && secondCount == "1" && fourth == "1" && thirdCount == "2"
  }

  /// `cors-preflight-cache-tainted.any.js`: an entry made with a tainted origin (`null`) is
  /// not used for an untainted request, nor the other way round.
  @Test func corsPreflightCacheTainted() async throws {
    let page = WPTPage(Self.directory + "cors-preflight-cache-tainted.any.html")
    let outcomes = [
      (
        "Tainted CORS preflight cache entry is not reused for untainted requests",
        try await Self.taintedThenUntainted(page, taintedFirst: true)
      ),
      (
        "Untainted CORS preflight cache entry is not reused for tainted requests",
        try await Self.taintedThenUntainted(page, taintedFirst: false)
      ),
    ]
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-preflight-cache-tainted.any.js")
      .check(outcomes)
  }

  static func taintedThenUntainted(_ page: WPTPage, taintedFirst: Bool) async throws -> Bool {
    let corsURL = WPTCORSTests.originWithDifferentPort + resources + "preflight.py"
    let token = UUID().uuidString
    let target = cachedURL(token, allowHeaders: "x-test-header")
      .replacingOccurrences(of: Self.corsURL, with: corsURL)
    let redirect =
      WPTPage.remoteOrigin + resources + "redirect.py?allow_headers=x-test-header&location="
      + WPTCORSExposeTests.encoded(target)
    let urls = taintedFirst ? [redirect, target] : [target, redirect]
    _ = try await ask(page, corsURL, token: token, "clear-stash")
    var passed = true
    for (index, url) in urls.enumerated() {
      let didPreflight = try await post(page, url, header: ("x-test-header", "test\(index + 1)"))
      let recorded = try await ask(page, corsURL, token: token, "clear-stash")
      passed = passed && didPreflight == "1" && recorded == "1"
    }
    return passed
  }

  /// `cors-preflight-redirect.any.js`: a redirected preflight is a network error; a redirect
  /// after the preflight is followed, and its target preflighted too.
  @Test func corsPreflightRedirect() async throws {
    let page = WPTPage(Self.directory + "cors-preflight-redirect.any.html")
    let redirectURL = WPTPage.remoteOrigin + Self.resources + "redirect.py"
    let location = WPTPage.remoteOrigin + Self.resources + "preflight.py"
    var outcomes: [(name: String, passed: Bool)] = []
    for code in [301, 302, 303, 307, 308] {
      for redirectsPreflight in [true, false] {
        var url =
          redirectURL + "?token=\(UUID().uuidString)&max_age=0&redirect_status=\(code)"
          + "&location=" + WPTCORSExposeTests.encoded(location)
        if redirectsPreflight { url += "&redirect_preflight" }
        url += "&allow_headers=x-force-preflight"
        let response = await page.fetch(
          try Self.request(page, url, headers: [("x-force-preflight", "")]))
        let passed =
          redirectsPreflight
          ? response.isNetworkError
          : response.status == 200 && response.headerList.get("x-did-preflight") == "1"
        let name =
          redirectsPreflight
          ? "Redirection \(code) on preflight failed"
          : "Redirection \(code) after preflight succeeded"
        outcomes.append((name, passed))
      }
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-preflight-redirect.any.js").check(outcomes)
  }

  /// `cors-redirect-preflight.any.js`: a request redirected to another origin is preflighted
  /// there.
  @Test func corsRedirectPreflight() async throws {
    let page = WPTPage(Self.directory + "cors-redirect-preflight.any.html")
    let redirect = Self.resources + "redirect.py"
    let preflight = Self.resources + "preflight.py"
    let remote = WPTPage.remoteOrigin
    let cases = [
      ("same origin to cors", WPTPage.origin + redirect, remote + preflight),
      ("cors to same origin", remote + redirect, WPTPage.origin + preflight),
      ("cors to another cors", remote + redirect, WPTCORSTests.originWithDifferentPort + preflight),
    ]
    var outcomes: [(name: String, passed: Bool)] = []
    for code in [301, 302, 303, 307, 308] {
      for (description, redirectURL, location) in cases {
        let base = redirectURL + "?token=\(UUID().uuidString)&max_age=0&redirect_status=\(code)"
        let success =
          base + "&allow_headers=x-w3c&location="
          + WPTCORSExposeTests.encoded(location + "?allow_headers=x-w3c")
        let succeeded = await page.fetch(
          try Self.request(page, success, headers: [("x-w3c", "test")]))
        let title = "Redirect \(code): \(description) (preflight after redirection "
        outcomes.append(
          (
            title + "success case)",
            succeeded.status == 200 && succeeded.headerList.get("x-did-preflight") == "1"
          ))
        let failure =
          redirectURL + "?token=\(UUID().uuidString)&max_age=0&redirect_status=\(code)"
          + "&location=" + WPTCORSExposeTests.encoded(location)
        let failed = await page.fetch(try Self.request(page, failure, headers: [("x-w3c", "test")]))
        outcomes.append((title + "failure case)", failed.isNetworkError))
      }
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-redirect-preflight.any.js").check(outcomes)
  }
}
