import Cookies
import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/credentials/cookies.any.js`, ported from its script at
/// commit 81d7e265a21b36ca4e752e6359d2024d8fffba78: cookies a same-origin response sets are
/// stored and sent again only as the credentials mode allows. Each test gets a cookie store of
/// its own, so upstream's cleaning fetches are left out.
@Suite struct WPTCookiesTests {
  static let page = "/fetch/api/credentials/cookies.any.html"
  static let resources = "../resources/"

  /// One `cookies(...)` call: the credentials mode of the fetch that sets the cookies, and of
  /// the one that checks what is sent.
  struct Case {
    var name: String
    var setMode: CredentialsMode
    var checkMode: CredentialsMode
    var cookies: [String]
  }

  static let cases = [
    Case(name: "Include mode: 1 cookie", setMode: .include, checkMode: .include, cookies: ["a=1"]),
    Case(
      name: "Include mode: 2 cookies", setMode: .include, checkMode: .include,
      cookies: ["b=2", "c=3"]),
    Case(name: "Omit mode: discard cookies", setMode: .omit, checkMode: .omit, cookies: ["d=4"]),
    Case(
      name: "Omit mode: no cookie is stored", setMode: .omit, checkMode: .include,
      cookies: ["e=5"]),
    Case(
      name: "Omit mode: no cookie is sent", setMode: .include, checkMode: .omit,
      cookies: ["f=6"]),
    Case(
      name: "Same-origin mode: 1 cookie", setMode: .sameOrigin, checkMode: .sameOrigin,
      cookies: ["a=1"]),
    Case(
      name: "Same-origin mode: 2 cookies", setMode: .sameOrigin, checkMode: .sameOrigin,
      cookies: ["b=2", "c=3"]),
  ]

  @Test func cookies() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    for testCase in Self.cases {
      outcomes.append((testCase.name, try await Self.passes(testCase)))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/credentials/cookies.any.js").check(outcomes)
  }

  static func passes(_ testCase: Case) async throws -> Bool {
    let page = WPTPage(Self.page, cookieStore: InMemoryCookieStore())
    let setCookies = testCase.cookies.map { "header(Set-Cookie,\($0),True)" }
    let setURL = resources + "top.txt?pipe=" + setCookies.joined(separator: "|")
    let set = await page.fetch(
      try #require(page.request(setURL, WPTRequestInit(credentials: testCase.setMode))))
    let checkURL = resources + "inspect-headers.py?headers=cookie"
    let check = await page.fetch(
      try #require(page.request(checkURL, WPTRequestInit(credentials: testCase.checkMode))))
    let isSent = testCase.setMode != .omit && testCase.checkMode != .omit
    let expected = isSent ? testCase.cookies.joined(separator: "; ") : nil
    return set.status == 200 && set.type == .basic && check.status == 200
      && check.type == .basic && !check.headerList.contains("Cookie")
      && check.headerList.get("x-request-cookie") == expected
  }
}
