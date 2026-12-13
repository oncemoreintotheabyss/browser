import Foundation
import Testing
import WebURL

@testable import Fetch

/// web-platform-tests' `fetch/api/cors/` files on what a CORS-preflight response must say and
/// what a preflight carries, ported from their scripts at commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78: `cors-preflight-star.any.js`,
/// `cors-preflight-referrer.any.js`, `cors-preflight-safelist-value-size.any.js`,
/// `cors-preflight-response-validation.any.js`, and `cors-preflight-unterminated-body.any.js`.
@Suite struct WPTCORSPreflightRulesTests {
  static let directory = WPTCORSPreflightTests.directory
  static let corsURL = WPTCORSPreflightTests.corsURL

  static func request(
    _ page: WPTPage,
    _ url: String,
    method: String = "GET",
    headers: [(String, String)] = []
  ) throws -> Request {
    try WPTCORSPreflightTests.request(page, url, method: method, headers: headers)
  }

  /// `cors-preflight-star.any.js`: `*` allows any method and header name without credentials,
  /// only the literal `*` with them, and never `Authorization`.
  @Test func corsPreflightStar() async throws {
    let page = WPTPage(Self.directory + "cors-preflight-star.any.html")
    var outcomes: [(name: String, passed: Bool)] = []
    for starCase in StarCase.all {
      var url = Self.corsURL + "?"
      if starCase.withCredentials { url += "origin=\(WPTPage.origin)&credentials&" }
      url += "allow_methods=\(starCase.allowMethod)&allow_headers=\(starCase.allowHeader)&"
      var request = try Self.request(
        page, url, method: starCase.useMethod, headers: starCase.useHeader.map { [$0] } ?? [])
      if starCase.withCredentials { request.credentialsMode = .include }
      let response = await page.fetch(request)
      let passed =
        starCase.succeeds
        ? response.headerList.get("x-origin") == WPTPage.origin : response.isNetworkError
      outcomes.append((starCase.name, passed))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-preflight-star.any.js").check(outcomes)
  }

  /// `cors-preflight-referrer.any.js`: the preflight carries the request's `Referer`, as its
  /// policy makes it.
  @Test func corsPreflightReferrer() async throws {
    let page = WPTPage(Self.directory + "cors-preflight-referrer.any.html")
    let origin = WPTPage.origin + "/"
    let location = page.url.serialized
    let myReferrer = WPTPage.origin + Self.directory + "myreferrer"
    var outcomes: [(name: String, passed: Bool)] = []
    let cases: [(ReferrerPolicy, expected: [String])] = [
      (.noReferrer, ["", ""]), (.none, [origin, origin]),
      (.noReferrerWhenDowngrade, [location, myReferrer]), (.origin, [origin, origin]),
      (.originWhenCrossOrigin, [origin, origin]), (.unsafeURL, [location, myReferrer]),
    ]
    for (policy, expected) in cases {
      let title = policy == .none ? "\"\"" : policy.rawValue
      for (referrer, expectedReferrer) in zip([nil, "myreferrer"], expected) {
        let passed = try await Self.sendsReferrer(
          page, policy: policy, referrer: referrer, expected: expectedReferrer)
        let shown = referrer.map { "'\($0)'" } ?? "default"
        outcomes.append(("Referrer policy: \(title) and referrer: \(shown)", passed))
      }
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-preflight-referrer.any.js").check(outcomes)
  }

  static func sendsReferrer(
    _ page: WPTPage,
    policy: ReferrerPolicy,
    referrer: String?,
    expected: String
  ) async throws -> Bool {
    let url =
      corsURL + "?token=\(UUID().uuidString)&max_age=0&allow_headers=x-force-preflight"
    var request = try request(page, url, headers: [("x-force-preflight", "")])
    request.referrerPolicy = policy
    if let referrer {
      request.referrer = .url(try #require(WebURL(referrer, base: page.url)))
    }
    let response = await page.fetch(request)
    let headers = response.headerList
    return response.status == 200 && headers.get("x-did-preflight") == "1"
      && headers.get("x-preflight-referrer") == expected && headers.get("x-referrer") == expected
      && headers.get("x-control-request-headers") == ""
  }

  /// `cors-preflight-safelist-value-size.any.js`: safelisted values over 1,024 bytes in all
  /// need a preflight.
  @Test func corsPreflightSafelistValueSize() async throws {
    let page = WPTPage(Self.directory + "cors-preflight-safelist-value-size.any.html")
    let prefix = "Combined safelisted value size "
    var outcomes: [(name: String, passed: Bool)] = [
      (
        prefix + "of 1024 bytes does not need a CORS-preflight",
        try await Self.sizeCase(page, Self.safelistedEntries("Accept", 1024), expected: nil)
      ),
      (
        prefix + "above 1024 bytes needs a CORS-preflight",
        try await Self.sizeCase(page, Self.safelistedEntries("Accept", 1025), expected: "accept")
      ),
      (
        "Combined Content-Language value size above 1024 bytes needs a CORS-preflight",
        try await Self.sizeCase(
          page, Self.safelistedEntries("Content-Language", 1200), expected: "content-language")
      ),
      (
        prefix + "above 1024 bytes across header names needs a CORS-preflight",
        try await Self.sizeCase(
          page,
          Self.safelistedEntries("Accept", 600) + Self.safelistedEntries("Content-Language", 600),
          expected: "accept,content-language")
      ),
    ]
    let denied = Self.corsURL + "?token=\(UUID().uuidString)&max_age=0&preflight_status=400"
    let deniedResponse = await page.fetch(
      try Self.request(page, denied, headers: Self.safelistedEntries("Accept", 1200)))
    outcomes.append(
      (
        "A denied CORS-preflight prevents the request when the combined safelisted value size is "
          + "above 1024 bytes", deniedResponse.isNetworkError
      ))
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-preflight-safelist-value-size.any.js")
      .check(outcomes)
  }

  /// `safelistValueSizeTest(...)`: whether a preflight asked for `expected`, or, for `nil`,
  /// none was made.
  static func sizeCase(
    _ page: WPTPage,
    _ entries: [(String, String)],
    expected: String?
  ) async throws -> Bool {
    var url = corsURL + "?token=\(UUID().uuidString)&max_age=0&control_request_headers"
    if let expected { url += "&allow_methods=GET&allow_headers=" + expected }
    let response = await page.fetch(try request(page, url, headers: entries))
    let headers = response.headerList
    guard response.status == 200 else { return false }
    guard let expected else { return headers.get("x-did-preflight") == "0" }
    return headers.get("x-did-preflight") == "1"
      && headers.get("x-control-request-headers") == expected
  }

  /// `safelistedEntries(name, totalSize)`: values of at most 128 bytes adding up to `total`.
  static func safelistedEntries(_ name: String, _ total: Int) -> [(String, String)] {
    stride(from: 0, to: total, by: 128).map { start in
      (name, String(repeating: "a", count: min(128, total - start)))
    }
  }

  /// `cors-preflight-response-validation.any.js`: a preflight response whose allow lists do
  /// not parse refuses the request.
  @Test func corsPreflightResponseValidation() async throws {
    let page = WPTPage(Self.directory + "cors-preflight-response-validation.any.html")
    let cases = [
      ("Preflight response with a bad Access-Control-Allow-Headers", ",Bad value", ""),
      (
        "Preflight response with a bad Access-Control-Allow-Methods", "", "&allow_methods=Bad value"
      ),
    ]
    var outcomes: [(name: String, passed: Bool)] = []
    for (name, extraHeaders, extraMethods) in cases {
      let url =
        Self.corsURL + "?token=\(UUID().uuidString)&max_age=0&allow_headers=x-force-preflight"
        + extraHeaders + extraMethods
      let refused = await page.fetch(
        try Self.request(page, url, headers: [("x-force-preflight", "")]))
      let plain = await page.fetch(try Self.request(page, url))
      outcomes.append(
        (name, refused.isNetworkError && plain.headerList.get("x-did-preflight") == "1"))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-preflight-response-validation.any.js")
      .check(outcomes)
  }

  /// `cors-preflight-unterminated-body.any.js`: a preflight response's body is not waited for.
  /// Against wptserve's `preflight-unterminated-body.py`.
  @Test(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
  func corsPreflightUnterminatedBody() async throws {
    let server = try #require(WPTServer.current)
    let page = try WPTPage(
      Self.directory + "cors-preflight-unterminated-body.any.html", server: server)
    let url = try server.url(
      "http", subdomain: "www1",
      path: WPTCORSPreflightTests.resources
        + "preflight-unterminated-body.py?token=\(UUID().uuidString)"
    ).serialized
    let response = await page.fetch(
      try Self.request(page, url, headers: [("x-preflight-test", "1")]))
    let body = try await response.body?.allBytes() ?? []
    let outcomes = [
      (
        "CORS preflight response with a body that never terminates does not stall the fetch",
        response.status == 200 && body == Array("actual request".utf8)
      )
    ]
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-preflight-unterminated-body.any.js")
      .check(outcomes)
  }
}
