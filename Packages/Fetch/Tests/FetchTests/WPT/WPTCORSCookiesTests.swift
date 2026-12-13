import Cookies
import Foundation
import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/cors/cors-cookies.any.js` and `cors-cookies-redirect.any.js`,
/// ported from their scripts at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78: a CORS
/// request stores and sends cookies only in "include" mode, and only those of its own host,
/// redirects included. What `inspect-headers.py` echoes is read from the CORS response.
@Suite struct WPTCORSCookiesTests {
  static let local = WPTPage.origin
  static let remote = WPTPage.remoteOrigin
  static let otherRemote = "http://www.web-platform.test:8000"
  static let resources = WPTCORSTests.resources

  /// The pipe that lets the page read a response with credentials.
  static let allowPipe =
    "header(Access-Control-Allow-Origin,\(WPTPage.origin))|header(Access-Control-Allow-Credentials,true)"

  /// One `corsCookies(...)` call: where the cookies are set, and where they are checked.
  struct Case {
    var name: String
    var setOrigin: String
    var checkOrigin: String
    var mode: CredentialsMode
    var cookie: String
  }

  static let cases = [
    Case(
      name: "Omit mode: no cookie sent", setOrigin: local, checkOrigin: local, mode: .omit,
      cookie: "g=7"),
    Case(
      name: "Include mode: 1 cookie", setOrigin: remote, checkOrigin: remote, mode: .include,
      cookie: "a=1"),
    Case(
      name: "Include mode: local cookies are not sent with remote request", setOrigin: local,
      checkOrigin: remote, mode: .include, cookie: "c=3"),
    Case(
      name: "Include mode: remote cookies are not sent with local request", setOrigin: remote,
      checkOrigin: local, mode: .include, cookie: "d=4"),
    Case(
      name: "Same-origin mode: cookies are discarded in cors request", setOrigin: remote,
      checkOrigin: remote, mode: .sameOrigin, cookie: "f=6"),
    Case(
      name: "Include mode: remote cookies are not sent with other remote request",
      setOrigin: remote, checkOrigin: otherRemote, mode: .include, cookie: "e=5"),
  ]

  @Test func corsCookies() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    for testCase in Self.cases {
      outcomes.append((testCase.name, try await Self.passes(testCase)))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-cookies.any.js").check(outcomes)
  }

  static func passes(_ testCase: Case) async throws -> Bool {
    let page = WPTPage(
      WPTCORSTests.directory + "cors-cookies.any.html", cookieStore: InMemoryCookieStore())
    let requestInit = WPTRequestInit(credentials: testCase.mode)
    let setURL =
      testCase.setOrigin + resources + "top.txt?pipe=" + allowPipe
      + "|header(Set-Cookie,\(testCase.cookie),True)"
    let set = await page.fetch(try #require(page.request(setURL, requestInit)))
    let checkURL = testCase.checkOrigin + resources + "inspect-headers.py?cors&headers=cookie"
    let check = await page.fetch(try #require(page.request(checkURL, requestInit)))
    let isSent = testCase.mode == .include && testCase.setOrigin == testCase.checkOrigin
    return set.status == 200 && check.status == 200 && !check.headerList.contains("Cookie")
      && check.headerList.get("x-request-cookie") == (isSent ? testCase.cookie : nil)
  }

  /// `cors-cookies-redirect.any.js`: a CORS request redirected to another origin carries that
  /// origin's cookies, with and without a preflight.
  @Test func corsCookiesRedirect() async throws {
    let page = WPTPage(
      WPTCORSTests.directory + "cors-cookies-redirect.any.html",
      cookieStore: InMemoryCookieStore())
    let differentPort = WPTCORSTests.originWithDifferentPort
    let setCookies = [(Self.remote, "a=1"), (differentPort, "a=2")]
    var outcomes = [(name: "Set cookies", passed: try await Self.set(setCookies, on: page))]
    for usesPreflight in [false, true] {
      let response = try await Self.redirectToCheck(on: page, usesPreflight: usesPreflight)
      let name =
        "Testing credentials after cross-origin redirection with CORS and "
        + (usesPreflight ? "" : "no ") + "preflight"
      outcomes.append((name, response.headerList.get("x-request-cookie") == "a=2"))
    }
    let clearCookies = [
      (Self.remote, "a=1%3B%20max-age=0"), (differentPort, "a=2%3B%20max-age=0"),
    ]
    outcomes.append(("Clean cookies", try await Self.set(clearCookies, on: page)))
    try Ratchet(upstreamPath: "wpt/fetch/api/cors/cors-cookies-redirect.any.js").check(outcomes)
  }

  /// Fetches `top.txt` on each origin with its `Set-Cookie`: whether none was a network error.
  static func set(_ cookies: [(String, String)], on page: WPTPage) async throws -> Bool {
    var isSet = true
    for (origin, cookie) in cookies {
      let url = origin + resources + "top.txt?pipe=" + allowPipe + "|header(Set-Cookie,\(cookie))"
      let response = await page.fetch(
        try #require(page.request(url, WPTRequestInit(credentials: .include))))
      isSet = isSet && !response.isNetworkError
    }
    return isSet
  }

  static func redirectToCheck(on page: WPTPage, usesPreflight: Bool) async throws -> Response {
    let check =
      WPTCORSTests.originWithDifferentPort
      + "/fetch/api/resources/inspect-headers.py?cors&headers=cookie"
    let location = check.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? check
    let url =
      remote + resources + "redirect.py?token=\(usesPreflight)&max_age=0&redirect_status=301"
      + "&location=\(location)&allow_headers=a&headers=Cookie"
    var requestInit = WPTRequestInit(credentials: .include)
    if usesPreflight { requestInit.headers = [("a", "b")] }
    return await page.fetch(try #require(page.request(url, requestInit)))
  }
}
