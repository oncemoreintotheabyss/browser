import Foundation
import Testing
import WebURL

@testable import Fetch

/// web-platform-tests' `fetch/api/redirect/` tests, ported from their scripts at commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78. Each test keeps upstream's name; the server side
/// is `WPTRedirect` (a port of `redirect.py`) and fixture files, and what the tests read from
/// the echoing server is read from the requests `FixtureNetwork` received.
@Suite struct WPTRedirectTests {
  static let resources = "/fetch/api/resources/"

  /// `redirect-method.any.js`: the method, body, and body headers after each redirect status.
  @Test func redirectMethod() async throws {
    let body = "this is my body"
    let blob = "it's me the blob! and more blob!"
    let cases = [
      MethodCase(301, "GET", nil, "GET", false), MethodCase(301, "POST", body, "GET", true),
      MethodCase(301, "HEAD", nil, "HEAD", false), MethodCase(302, "GET", nil, "GET", false),
      MethodCase(302, "POST", body, "GET", true), MethodCase(302, "HEAD", nil, "HEAD", false),
      MethodCase(303, "GET", nil, "GET", false), MethodCase(303, "POST", body, "GET", true),
      MethodCase(303, "HEAD", nil, "HEAD", false), MethodCase(303, "TESTING", nil, "GET", true),
      MethodCase(307, "GET", nil, "GET", false), MethodCase(307, "POST", body, "POST", false),
      MethodCase(307, "POST", blob, "POST", false), MethodCase(307, "HEAD", nil, "HEAD", false),
    ]
    var outcomes: [(name: String, passed: Bool)] = []
    for testCase in cases {
      let page = WPTPage("/fetch/api/redirect/redirect-method.any.html")
      let url = Self.resources + "redirect.py?redirect_status=\(testCase.status)&location=method.py"
      var request = try #require(page.request(url))
      request.method = Method(testCase.method)
      request.redirectMode = .follow
      for (name, value) in Self.bodyHeaders { request.headerList.append(name: name, value: value) }
      request.body = testCase.body.map { Array($0.utf8) }
      let response = await page.fetch(request)
      let last = page.network.requests.last
      let keepsBody = testCase.expected == "POST"
      let passed =
        response.status == 200 && response.type == .basic && response.urlList.count == 2
        && last?.method.rawValue == testCase.expected
        && Self.bodyHeaders.allSatisfy {
          last?.headerList.get($0.0) == (testCase.strips ? nil : $0.1)
        }
        && (last?.body != nil) == keepsBody
        && last?.headerList.get("Content-Length")
          == (keepsBody ? testCase.body.map { String($0.utf8.count) } : nil)
      outcomes.append((testCase.name, passed))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/redirect/redirect-method.any.js").check(outcomes)
  }

  static let bodyHeaders = [
    ("Content-Encoding", "Identity"), ("Content-Language", "en-US"), ("Content-Location", "foo"),
  ]

  /// `redirect-count.any.js`: 20 redirects are followed, a 21st is a network error.
  @Test func redirectCount() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    for status in [301, 302, 303, 307, 308] {
      for maxCount in [20, 21] {
        let page = WPTPage("/fetch/api/redirect/redirect-count.any.html")
        let location = Self.resources + "redirect.py"
        let url =
          Self.resources
          + "redirect.py?max_age=0&redirect_status=\(status)&max_count=\(maxCount)&location=\(location)"
        let response = await page.fetch(try #require(page.request(url)))
        let body = try? await response.body?.allBytes()
        let passed =
          maxCount == 20
          ? response.status == 200 && body == Array("20".utf8)
          : response.isNetworkError
        outcomes.append(("Redirect \(status) \(maxCount) times", passed))
      }
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/redirect/redirect-count.any.js").check(outcomes)
  }

  /// `redirect-schemes.any.js` and `redirect-to-dataurl.any.js`: a redirect to anything but
  /// HTTP(S) is a network error.
  @Test func redirectSchemes() async throws {
    let locations = [
      "mailto:a@a.com", "data:,HI", "facetime:a@a.org", "about:blank", "about:unicorn",
      "blob:djfksfjs",
    ]
    var outcomes: [(name: String, passed: Bool)] = []
    for location in locations {
      let page = WPTPage("/fetch/api/redirect/redirect-schemes.any.html")
      let response = await page.fetch(
        try #require(page.request("../resources/redirect.py?location=" + location)))
      outcomes.append(("../resources/redirect.py?location=" + location, response.isNetworkError))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/redirect/redirect-schemes.any.js").check(outcomes)
  }

  @Test func redirectToDataURL() async throws {
    let modes: [(name: String, mode: RequestMode)] = [
      ("same-origin redirection (cors mode)", .cors),
      ("same-origin redirection (no-cors mode)", .noCORS),
      ("same-origin redirection (same-origin mode)", .sameOrigin),
      ("cross-origin redirection (cors mode)", .cors),
      ("cross-origin redirection (no-cors mode)", .noCORS),
    ]
    var outcomes: [(name: String, passed: Bool)] = []
    for testCase in modes {
      let page = WPTPage("/fetch/api/redirect/redirect-to-dataurl.any.html")
      let origin = testCase.name.hasPrefix("cross") ? WPTPage.remoteOrigin : WPTPage.origin
      let url =
        origin + Self.resources
        + "redirect.py?cors&location=data%3Atext%2Fplain%3Bbase64%2CcmVzcG9uc2UncyBib2R5"
      let response = await page.fetch(try #require(page.request(url, mode: testCase.mode)))
      outcomes.append(("Testing data URL loading after " + testCase.name, response.isNetworkError))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/redirect/redirect-to-dataurl.any.js").check(outcomes)
  }
}

/// One `redirectMethod(...)` call of `redirect-method.any.js`.
struct MethodCase {
  var status: Int
  var method: String
  var body: String?
  var expected: String
  var strips: Bool

  init(_ status: Int, _ method: String, _ body: String?, _ expected: String, _ strips: Bool) {
    self.status = status
    self.method = method
    self.body = body
    self.expected = expected
    self.strips = strips
  }

  /// Upstream's test name.
  var name: String {
    var name = "Redirect \(status) with \(method)"
    if status == 307, let body {
      name += body.hasPrefix("it's") ? " (blob body)" : " (string body)"
    }
    return name
  }
}
