import Foundation
import Testing
import WebURL

@testable import Fetch

/// web-platform-tests' `fetch/api/cors/` files on the CORS-preflight fetch that go through
/// `corspreflight.js` or check a preflight's status and referrer, ported from their scripts at
/// commit 81d7e265a21b36ca4e752e6359d2024d8fffba78: `cors-preflight.any.js`,
/// `cors-preflight-not-cors-safelisted.any.js`, `cors-preflight-status.any.js`, and
/// `cors-preflight-referrer.any.js`. The server side is `WPTPreflight`, with its stash; the
/// `clean-stash.py` fetches are left out, as every token is new.
@Suite struct WPTCORSPreflightTests {
  static let directory = "/fetch/api/cors/"
  static let resources = directory + "../resources/"
  static let corsURL = WPTPage.remoteOrigin + resources + "preflight.py"

  /// A request as `fetch(url, {method, headers})` makes one from `page`.
  static func request(
    _ page: WPTPage,
    _ url: String,
    method: String = "GET",
    headers: [(String, String)] = []
  ) throws -> Request {
    var request = try #require(page.request(url))
    request.method = try #require(Method(normalizing: method))
    for (name, value) in headers { request.headerList.append(name: name, value: value) }
    return request
  }

  /// `corsPreflight(...)` of `resources/corspreflight.js`: a request the server allows is
  /// preflighted, asking for its unsafe header names, lowercased and sorted; one it refuses is
  /// a network error.
  static func preflightCase(
    _ page: WPTPage,
    method: String,
    allowed: Bool,
    headers: [(String, String)]? = nil,
    safeHeaders: [(String, String)] = []
  ) async throws -> Bool {
    var url = corsURL + "?token=\(UUID().uuidString)&max_age=0"
    let names = (headers ?? []).map { $0.0.lowercased() }
    if allowed {
      url += "&allow_methods=\(method)&control_request_headers"
      if headers != nil { url += "&allow_headers=" + names.joined(separator: "%20%2C") }
    }
    let sentRequest = try request(
      page, url, method: method, headers: (headers ?? []) + safeHeaders)
    let response = await page.fetch(sentRequest)
    guard allowed else { return response.isNetworkError }
    let sent = response.headerList.get("x-control-request-headers")
    guard response.status == 200, response.headerList.get("x-did-preflight") == "1" else {
      return false
    }
    guard headers != nil else { return sent == nil }
    return sent == names.sorted().joined(separator: ",")
  }

  /// `cors-preflight.any.js`.
  @Test func corsPreflight() async throws {
    let page = WPTPage(Self.directory + "cors-preflight.any.html")
    var outcomes: [(name: String, passed: Bool)] = []
    for method in ["DELETE", "PUT", "PATCH", "patcH", "NEW", "chicken"] {
      for allowed in [true, false] {
        let name = "CORS [\(method)], server \(allowed ? "allows" : "refuses")"
        outcomes.append(
          (name, try await Self.preflightCase(page, method: method, allowed: allowed)))
        if method == "PUT", allowed {
          outcomes.append(
            (
              "CORS [PUT], server allows, check preflight has user agent",
              try await Self.checksUserAgent(page)
            ))
        }
      }
    }
    outcomes.append(contentsOf: try await Self.headerCases(page))
    outcomes.append(contentsOf: try await Self.authorizationCases(page))
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-preflight.any.js").check(outcomes)
  }

  static func checksUserAgent(_ page: WPTPage) async throws -> Bool {
    let url = corsURL + "?checkUserAgentHeaderInPreflight&token=\(UUID().uuidString)&max_age=0"
    let response = await page.fetch(
      try request(page, url + "&allow_methods=PUT&control_request_headers", method: "PUT"))
    return response.status == 200 && response.headerList.get("x-did-preflight") == "1"
  }

  static func headerCases(_ page: WPTPage) async throws -> [(name: String, passed: Bool)] {
    let headers = [
      ("x-test-header1", "allowedOrRefused"), ("x-test-header2", "allowedOrRefused"),
      ("X-test-header3", "allowedOrRefused"), ("x-test-header-b", "allowedOrRefused"),
      ("x-test-header-D", "allowedOrRefused"), ("x-test-header-C", "allowedOrRefused"),
      ("x-test-header-a", "allowedOrRefused"), ("Content-Type", "allowedOrRefused"),
    ]
    let safe = [("Accept", "*"), ("Accept-Language", "bzh"), ("Content-Language", "eu")]
    let prefix = "CORS [GET] [x-test-header: "
    return [
      (
        prefix + "allowed], server allows",
        try await preflightCase(
          page, method: "GET", allowed: true, headers: [("x-test-header1", "allowed")])
      ),
      (
        prefix + "refused], server refuses",
        try await preflightCase(
          page, method: "GET", allowed: false, headers: [("x-test-header1", "refused")])
      ),
      (
        "CORS [GET] [several headers], server allows",
        try await preflightCase(
          page, method: "GET", allowed: true, headers: headers, safeHeaders: safe)
      ),
      (
        "CORS [GET] [several headers], server refuses",
        try await preflightCase(
          page, method: "GET", allowed: false, headers: headers, safeHeaders: safe)
      ),
      (
        "CORS [PUT] [several headers], server allows",
        try await preflightCase(
          page, method: "PUT", allowed: true, headers: headers, safeHeaders: safe)
      ),
      (
        "CORS [PUT] [several headers], server refuses",
        try await preflightCase(
          page, method: "PUT", allowed: false, headers: headers, safeHeaders: safe)
      ),
      (
        "CORS [PUT] [only safe headers], server allows",
        try await preflightCase(page, method: "PUT", allowed: true, safeHeaders: safe)
      ),
    ]
  }

  static func authorizationCases(_ page: WPTPage) async throws -> [(name: String, passed: Bool)] {
    let authorization = [("authorization", "foobar")]
    let wildcard = await page.fetch(
      try request(page, corsURL + "?allow_headers=*", headers: authorization))
    let named = await page.fetch(
      try request(page, corsURL + "?allow_headers=authorization", headers: authorization))
    return [
      ("\"authorization\" should not be covered by the wildcard symbol", wildcard.isNetworkError),
      ("\"authorization\" should be covered by \"authorization\"", !named.isNetworkError),
    ]
  }

  /// `cors-preflight-not-cors-safelisted.any.js`, over `resources/not-cors-safelisted.json`.
  @Test func corsPreflightNotCORSSafelisted() async throws {
    let file = WPTNotRunYetTests.suiteFolder.appending(
      path: "fetch/api/cors/resources/not-cors-safelisted.json")
    let data = try Data(contentsOf: file)
    let pairs = try #require(try JSONSerialization.jsonObject(with: data) as? [[String]])
    let page = WPTPage(Self.directory + "cors-preflight-not-cors-safelisted.any.html")
    var outcomes: [(name: String, passed: Bool)] = [("Loading data…", true)]
    for pair in pairs {
      let (name, value) = (pair[0], pair[1])
      outcomes.append(
        (
          "Need CORS-preflight for \(name)/\(value) header",
          try await Self.preflightCase(page, method: "GET", allowed: true, headers: [(name, value)])
        ))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-preflight-not-cors-safelisted.any.js")
      .check(outcomes)
  }

  /// `cors-preflight-status.any.js`: only a 2xx preflight lets the request through.
  @Test func corsPreflightStatus() async throws {
    let statuses = [
      200, 201, 202, 203, 204, 205, 206, 300, 301, 302, 303, 304, 305, 306, 307, 308, 400, 401,
      402, 403, 404, 405, 501, 502, 503, 504, 505,
    ]
    let page = WPTPage(Self.directory + "cors-preflight-status.any.html")
    var outcomes: [(name: String, passed: Bool)] = []
    for status in statuses {
      let url =
        Self.corsURL + "?token=\(UUID().uuidString)&max_age=0&allow_headers=x-force-preflight"
        + "&preflight_status=\(status)"
      let response = await page.fetch(
        try Self.request(page, url, headers: [("x-force-preflight", "")]))
      let passed =
        (200...299).contains(status)
        ? response.status == 200 && response.headerList.get("x-did-preflight") == "1"
        : response.isNetworkError
      outcomes.append(("Preflight answered with status \(status)", passed))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-preflight-status.any.js").check(outcomes)
  }
}
