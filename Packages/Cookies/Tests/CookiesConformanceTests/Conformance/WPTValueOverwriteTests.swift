import Cookies
import Testing
import WebURL

@testable import CookiesTestSupport

/// Ported from web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`:
/// `cookies/value/value-overwrite.https.window.js`. Each case sets a cookie and then the same
/// cookie with another value, through `Set-Cookie` from `/cookies/resources/cookie.py` (in
/// separate responses or in one) or through `document.cookie`, and reads the value back from
/// the `Cookie` header `/cookies/resources/list.py` gets, or from `document.cookie`. The page
/// is at `https://web-platform.test`; every request is same-origin.
struct WPTValueOverwriteTests {
  private struct Case {
    var name: String
    var cookies: [String]
    var expected: String
    var isDocument = false
  }

  private static let origin = "https://web-platform.test"
  private static let cookieName = "value-overwrite"
  private static let expires = "Expires=Fri, 01 Jan 2100 00:00:00 GMT"

  private static let attributeSets = [
    "Path=/",
    "Path=/; Secure",
    "Path=/; HttpOnly",
    "Path=/; SameSite=Strict",
    "Path=/; SameSite=Lax",
    "Path=/; SameSite=None; Secure",
    "Path=/; \(expires)",
    "Path=/; Secure; HttpOnly; SameSite=Strict; \(expires)",
  ]

  @Test func overwrite() async throws {
    let upstreamFile = "cookies/value/value-overwrite.https.window.js"
    var outcomes: [Outcome] = []
    for testCase in Self.cases() {
      let value = try await run(testCase)
      outcomes.append(Outcome(name: testCase.name, passed: value == testCase.expected))
    }
    try Ratchet(
      name: WPTNotRunYetTests.row, suite: "wpt", path: upstreamFile,
      upstreamTotal: try WPTNotRunYetTests.upstreamTotal(of: upstreamFile)
    ).check(outcomes)
  }

  private static func cases() -> [Case] {
    let name = cookieName
    var cases: [Case] = []
    for attributes in attributeSets {
      let cookies = ["\(name)=1; \(attributes)", "\(name)=2; \(attributes)"]
      cases.append(
        Case(
          name: "Overwrite value via separate responses with '\(attributes)'", cookies: cookies,
          expected: "2"))
      cases.append(
        Case(
          name: "Overwrite value via a single response with '\(attributes)'", cookies: cookies,
          expected: "2"))
    }
    cases += [
      Case(
        name: "Overwrite value via a single response with 'Path=/; Max-Age=1000'",
        cookies: ["\(name)=1; Path=/; Max-Age=1000", "\(name)=2; Path=/; Max-Age=1000"],
        expected: "2"),
      Case(
        name: "Overwrite value with the empty value",
        cookies: ["\(name)=1; Path=/", "\(name)=; Path=/"], expected: ""),
      Case(
        name: "Overwrite the empty value with a value",
        cookies: ["\(name)=; Path=/", "\(name)=1; Path=/"], expected: "1"),
    ]
    for attributes in attributeSets where !attributes.contains("HttpOnly") {
      cases.append(
        Case(
          name: "Overwrite value via document.cookie with '\(attributes)'",
          cookies: ["\(name)=1; \(attributes)", "\(name)=2; \(attributes)"], expected: "2",
          isDocument: true))
    }
    return cases
  }

  /// The cookie's value as the test reads it, or nil when it is not there. Whether the
  /// cookies come in one response or two makes no difference to the store: each `Set-Cookie`
  /// is received on its own, in order.
  private func run(_ testCase: Case) async throws -> String? {
    let store = InMemoryCookieStore(clock: ManualClock())
    let page = WebURL("\(Self.origin)/cookies/value/value-overwrite.https.window.html")!
    let script = CookieRequest(url: page, sameSiteStatus: .sameSite, api: .nonHTTP)
    let setURL = WebURL("\(Self.origin)/cookies/resources/cookie.py?set=")!
    for cookie in testCase.cookies {
      let request =
        testCase.isDocument ? script : CookieRequest(url: setURL, sameSiteStatus: .sameSite)
      try await store.receive(setCookie: cookie, for: request)
    }
    let listURL = WebURL("\(Self.origin)/cookies/resources/list.py")!
    let cookieString =
      testCase.isDocument
      ? try await store.cookieString(for: script)
      : try await store.cookieString(for: CookieRequest(url: listURL, sameSiteStatus: .sameSite))
    return Self.value(of: Self.cookieName, in: cookieString)
  }

  /// The file's `cookieValue`.
  private static func value(of name: String, in cookieString: String) -> String? {
    for pair in cookieString.components(separatedBy: "; ") {
      guard let equals = pair.firstIndex(of: "=") else { continue }
      if pair[..<equals] == name { return String(pair[pair.index(after: equals)...]) }
    }
    return nil
  }
}
