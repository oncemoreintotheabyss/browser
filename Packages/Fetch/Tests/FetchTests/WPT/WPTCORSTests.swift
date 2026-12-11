import Foundation
import Testing
import WebURL

@testable import Fetch

/// web-platform-tests' `fetch/api/cors/` files whose requests need no CORS-preflight fetch,
/// ported from their scripts at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78:
/// `cors-basic.any.js`, `cors-no-preflight.any.js`, `cors-origin.any.js`,
/// `cors-redirect.any.js`, and `cors-multiple-origins.sub.any.js`. The server side is
/// `WPTPreflight`, `WPTRedirect`, and `top.txt` with `WPTPipe`; "no preflight was made" is
/// read as no `OPTIONS` request reaching the network.
@Suite struct WPTCORSTests {
  static let directory = "/fetch/api/cors/"
  static let resources = directory + "../resources/"

  /// `get_host_info()`'s origins, for wptserve's default ports.
  static let originWithDifferentPort = "http://web-platform.test:8001"
  static let httpsOrigin = "https://web-platform.test:8443"
  static let remoteOriginWithDifferentPort = "http://www1.web-platform.test:8001"
  static let httpsRemoteOrigin = "https://www1.web-platform.test:8443"

  /// `cors-basic.any.js`: a cross-origin `top.txt` with and without
  /// `Access-Control-Allow-Origin: *`, in "no-cors" and "cors" mode.
  @Test func corsBasic() async throws {
    let origins = [
      ("Same domain different port", Self.originWithDifferentPort),
      ("Same domain different protocol different port", Self.httpsOrigin),
      ("Cross domain basic usage", WPTPage.remoteOrigin),
      ("Cross domain different port", Self.remoteOriginWithDifferentPort),
      ("Cross domain different protocol", Self.httpsRemoteOrigin),
    ]
    var outcomes: [(name: String, passed: Bool)] = []
    for (description, origin) in origins {
      let page = WPTPage(Self.directory + "cors-basic.any.html")
      let url = origin + Self.resources + "top.txt"
      let allowCORS = url + "?pipe=header(Access-Control-Allow-Origin,*)"
      let opaque = await page.fetch(try #require(page.request(allowCORS, mode: .noCORS)))
      let opaqueBody = try await opaque.body?.allBytes() ?? []
      outcomes.append(
        (
          "\(description) [no-cors mode]",
          opaque.status == 0 && opaque.statusMessage.isEmpty && opaque.type == .opaque
            && opaqueBody.isEmpty
        ))
      let forbidden = await page.fetch(try #require(page.request(url)))
      outcomes.append(("\(description) [server forbid CORS]", forbidden.isNetworkError))
      let allowed = await page.fetch(try #require(page.request(allowCORS)))
      outcomes.append(
        ("\(description) [cors mode]", allowed.status == 200 && allowed.type == .cors))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-basic.any.js").check(outcomes)
  }

  /// `cors-no-preflight.any.js`: safelisted methods and headers reach `preflight.py` with no
  /// preflight.
  @Test func corsNoPreflight() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    for testCase in NoPreflightCase.cases {
      let page = WPTPage(Self.directory + "cors-no-preflight.any.html")
      let url = testCase.baseURL + Self.resources + "preflight.py?token=0&max_age=0"
      var request = try #require(page.request(url))
      request.method = Method(testCase.method)
      if let header = testCase.header {
        request.headerList.append(name: header.name, value: header.value)
      }
      let response = await page.fetch(request)
      let madePreflight = page.network.requests.contains { $0.method == Method("OPTIONS") }
      outcomes.append((testCase.description, response.status == 200 && !madePreflight))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-no-preflight.any.js").check(outcomes)
  }

  /// `cors-multiple-origins.sub.any.js`: a response listing several origins is a network
  /// error, whatever they are.
  @Test func corsMultipleOrigins() async throws {
    let lists = [
      ["\"\"", "http://example.com", WPTPage.origin],
      ["\"\"", "http://example.com", "*"],
      ["\"\"", WPTPage.origin, WPTPage.origin],
      ["*", "http://example.com", "*"],
      ["*", "http://example.com", WPTPage.origin],
      ["", "http://example.com", "https://example2.com"],
    ]
    var outcomes: [(name: String, passed: Bool)] = []
    for list in lists {
      let page = WPTPage(Self.directory + "cors-multiple-origins.sub.any.html")
      let joined = list.joined(separator: ", ")
      let encoded = joined.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? joined
      let url = Self.originWithDifferentPort + Self.resources + "preflight.py?origin=" + encoded
      let response = await page.fetch(try #require(page.request(url)))
      let name = "Listing multiple origins is illegal: " + list.joined(separator: ",")
      outcomes.append((name, response.isNetworkError))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-multiple-origins.sub.any.js")
      .check(outcomes)
  }
}

/// One `corsNoPreflight(...)` call of `cors-no-preflight.any.js`.
struct NoPreflightCase {
  var description: String
  var baseURL: String
  var method: String
  var header: Header?

  static let cases: [NoPreflightCase] = {
    let remote = WPTPage.remoteOrigin
    var cases = [
      NoPreflightCase("Cross domain basic usage [GET]", remote, "GET"),
      NoPreflightCase("Same domain different port [GET]", WPTCORSTests.originWithDifferentPort),
      NoPreflightCase(
        "Cross domain different port [GET]", WPTCORSTests.remoteOriginWithDifferentPort),
      NoPreflightCase("Cross domain different protocol [GET]", WPTCORSTests.httpsRemoteOrigin),
      NoPreflightCase(
        "Same domain different protocol different port [GET]", WPTCORSTests.httpsOrigin),
      NoPreflightCase("Cross domain [POST]", remote, "POST"),
      NoPreflightCase("Cross domain [HEAD]", remote, "HEAD"),
    ]
    let headers = [
      ("Accept", "*/*"), ("Accept-Language", "fr"), ("Content-Language", "fr"),
      ("Content-Type", "application/x-www-form-urlencoded"),
      ("Content-Type", "multipart/form-data"), ("Content-Type", "text/plain"),
      ("Content-Type", "text/plain;charset=utf-8"), ("Content-Type", "Text/Plain;charset=utf-8"),
    ]
    for (name, value) in headers {
      var testCase = NoPreflightCase("Cross domain [GET] [\(name): \(value)]", remote, "GET")
      testCase.header = Header(name: name, value: value)
      cases.append(testCase)
    }
    return cases
  }()

  init(_ description: String, _ baseURL: String, _ method: String = "GET") {
    self.description = description
    self.baseURL = baseURL
    self.method = method
  }
}
