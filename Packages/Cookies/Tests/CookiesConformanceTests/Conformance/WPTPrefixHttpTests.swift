import Cookies
import Testing

/// Ported from web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`:
/// `cookies/prefix/__Http.https.html` and `__Host-Http.https.html`, which test the prefixes of
/// draft-ietf-httpbis-layered-cookies. Each case runs as `cookies/resources/cookie-helper.sub.js`
/// does with a fresh store, in a page at `https://web-platform.test`:
///
/// - `set_prefixed_cookie_via_dom_test`: `document.cookie = "<name>=<value>;<params>"`, then
///   the cookie must (or must not) be in `document.cookie` and in the `Cookie` header of a
///   `fetch` of `/cookies/resources/list.py`.
/// - `set_prefixed_cookie_via_http_test`: a same-origin `fetch` of
///   `/cookies/resources/set.py?<name>=<value>;<params>` answers with that `Set-Cookie`, then the
///   cookie must (or must not) be in the `Cookie` header of a `fetch` of `list.py`.
struct WPTPrefixHttpTests {
  private struct Case {
    var title: String
    var params: String
    var isDOM = false
    var exists = false
  }

  private static let host = "web-platform.test"

  private static let httpCases = [
    Case(title: "__Http: Does not set via DOM 'Path=/'", params: "Path=/", isDOM: true),
    Case(
      title: "__Http: Does not set via DOM 'Secure; Path=/'", params: "Secure; Path=/",
      isDOM: true),
    Case(
      title: "__Http: Does not set via DOM 'Secure; Path=/; httponly'",
      params: "Secure; Path=/;httponly", isDOM: true),
    Case(title: "__Http: Does not set via HTTP with 'Path=/;' (without Secure)", params: "Path=/"),
    Case(title: "__Http: Does not set via HTTP with 'Secure; Path=/'", params: "Secure;Path=/"),
    Case(
      title: "__Http: Does set via HTTP with 'Secure; Path=/;httponly'",
      params: "Secure;Path=/;httponly", exists: true),
    Case(
      title: "__Http: Does set via HTTP with 'Secure; Path=/cookies/;httponly'",
      params: "Secure;Path=/cookies/;httponly", exists: true),
  ]

  private static let hostHTTPCases = [
    Case(
      title: "__Host-Http: Does not set via DOM 'Secure; Path=/'", params: "Secure; Path=/",
      isDOM: true),
    Case(
      title:
        "__Host-Http: Does not set via DOM with Domain attribute 'Secure; Path=/; Domain=\(host)'",
      params: "Secure; Path=/; Domain=\(host)", isDOM: true),
    Case(
      title: "__Host-Http: Does not set via HTTP with 'Secure; Path=/'", params: "Secure; Path=/"),
    Case(
      title: "__Host-Http: Set via HTTP with 'Secure; Path=/; httponly'",
      params: "Secure; Path=/;httponly", exists: true),
    Case(
      title: "__Host-Http: Does not set via HTTP with 'Secure; Path=/cookies/; httponly'",
      params: "Secure; Path=/cookies/;httponly"),
    Case(
      title: "__Host-Http: Does not set via HTTP with 'Path=/;' (without Secure)",
      params: "Path=/"),
    Case(
      title:
        "__Host-Http: Does not set via HTTP with Domain attribute 'Secure; Path=/; Domain=\(host)'",
      params: "Secure; Path=/; Domain=\(host)"),
  ]

  @Test func httpPrefix() async throws {
    try await check(Self.httpCases, prefix: "__Http-", file: "cookies/prefix/__Http.https.html")
  }

  @Test func hostHttpPrefix() async throws {
    try await check(
      Self.hostHTTPCases, prefix: "__Host-Http-", file: "cookies/prefix/__Host-Http.https.html")
  }

  private func check(_ cases: [Case], prefix: String, file: String) async throws {
    var outcomes: [Outcome] = []
    for testCase in cases {
      let page = WPTPage("https://\(Self.host)/\(file)")
      outcomes.append(
        Outcome(name: testCase.title, passed: try await run(testCase, prefix: prefix, page: page)))
    }
    try WPTNotRunYetTests.check(outcomes, upstreamFile: file)
  }

  private func run(_ testCase: Case, prefix: String, page: WPTPage) async throws -> Bool {
    let name = prefix + "prefixtestcookie"
    let value = "foo1"
    let cookie = "\(name)=\(value);\(testCase.params)"
    var inDocument = false
    if testCase.isDOM {
      try await page.setDocumentCookie(cookie)
      inDocument = WPTPage.value(of: name, in: try await page.documentCookie()) == value
    } else {
      try await page.receive([cookie], from: "/cookies/resources/set.py")
    }
    let header = try await page.cookieHeader(for: "/cookies/resources/list.py")
    let sent = WPTPage.value(of: name, in: header) == value
    return sent == testCase.exists && !inDocument
  }
}
