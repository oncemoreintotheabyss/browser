import Cookies
import Testing
import WebURL

@testable import CookiesTestSupport

/// Ported from web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`:
/// `cookies/prefix/__host.header.html`, `__host.header.https.html`, `__secure.header.html`,
/// and `__secure.header.https.html`. Each builds its cases in a loop over extra attributes,
/// as here, and runs `set_prefixed_cookie_via_http_test` from
/// `cookies/resources/cookie-helper.sub.js`: a credentialed `fetch` of
/// `<origin>/cookies/resources/set.py?<name>=<value>;<params>` answers with that `Set-Cookie`,
/// and a `fetch` of `<origin>/cookies/resources/list.py` must (or must not) send the cookie.
/// The page is at `web-platform.test`; the cross-site host is `not-web-platform.test`.
struct WPTPrefixHeaderTests {
  private struct Case {
    var title: String
    var prefix: String
    var params: String
    var origin: String
    var shouldExist: Bool
  }

  private static let host = "web-platform.test"
  private static let crossSiteHost = "not-web-platform.test"

  @Test(arguments: [false, true])
  func hostPrefix(isSecurePage: Bool) async throws {
    let page = isSecurePage ? "https://\(Self.host)" : "http://\(Self.host)"
    let label = isSecurePage ? "Secure origin" : "Non-secure origin"
    let extras =
      isSecurePage
      ? ["", "MaxAge=10", "HttpOnly"] : ["", "domain=\(Self.host)", "MaxAge=10", "HttpOnly"]
    var cases: [Case] = []
    for extra in extras {
      for prefix in ["__Host-", "__HoSt-"] {
        let title = String(prefix.dropLast())
        cases.append(
          Case(
            title: "\(title): \(label): Does not set 'Path=/;\(extra)'", prefix: prefix,
            params: "Path=/;\(extra)", origin: page, shouldExist: false))
      }
      for prefix in ["__Host-", "__HoSt-"] {
        let title = String(prefix.dropLast())
        let action = isSecurePage ? "Does set" : "Does not set"
        cases.append(
          Case(
            title: "\(title): \(label): \(action) 'Secure; Path=/;\(extra)'", prefix: prefix,
            params: "Secure; Path=/;\(extra)", origin: page, shouldExist: isSecurePage))
      }
      for prefix in ["__Host-", "__HoSt-"] {
        let title = String(prefix.dropLast())
        let params = "Secure; Path=/; Domain=\(Self.host); \(extra)"
        cases.append(
          Case(
            title: "\(title): Secure origin: Does not set '\(params)'", prefix: prefix,
            params: params, origin: page, shouldExist: false))
      }
    }
    for prefix in ["__Host-", "__HoSt-"] {
      let title = String(prefix.dropLast())
      let params = "Secure; Path=/cookies/resources/list.py"
      cases.append(
        Case(
          title: "\(title): \(label): Does not set '\(params)'", prefix: prefix, params: params,
          origin: page, shouldExist: false))
    }

    let file = isSecurePage ? "__host.header.https.html" : "__host.header.html"
    try await check(cases, upstreamFile: "cookies/prefix/\(file)")
  }

  @Test(arguments: [false, true])
  func securePrefix(isSecurePage: Bool) async throws {
    let page = isSecurePage ? "https://\(Self.host)" : "http://\(Self.host)"
    let label = isSecurePage ? "secure origin" : "Non-secure origin"
    let extras =
      isSecurePage
      ? ["", "MaxAge=10", "HttpOnly"] : ["", "domain=\(Self.host)", "MaxAge=10", "HttpOnly"]
    let secureParams = isSecurePage ? "Secure;Path=/;" : "Secure; Path=/;"
    var cases: [Case] = []
    for extra in extras {
      for prefix in ["__Secure-", "__SeCuRe-"] {
        let title = String(prefix.dropLast())
        cases.append(
          Case(
            title: "\(title): \(label): Should not set 'Path=/;\(extra)'", prefix: prefix,
            params: "Path=/;\(extra)", origin: page, shouldExist: false))
      }
      for prefix in ["__Secure-", "__SeCuRe-"] {
        let title = String(prefix.dropLast())
        let action = isSecurePage ? "Should set" : "Should not set"
        cases.append(
          Case(
            title: "\(title): \(label): \(action) '\(secureParams)\(extra)'", prefix: prefix,
            params: secureParams + extra, origin: page, shouldExist: isSecurePage))
      }
    }
    if isSecurePage {
      let crossSite = "https://\(Self.crossSiteHost)"
      for prefix in ["__Secure-", "__SeCuRe-"] {
        let title = String(prefix.dropLast())
        cases.append(
          Case(
            title: "\(title): secure origin: Should not set 'Path=/;domain=\(Self.crossSiteHost)'",
            prefix: prefix, params: "Path=/;SameSite=None;domain=\(Self.crossSiteHost)",
            origin: crossSite, shouldExist: false))
      }
      for prefix in ["__Secure-", "__SeCuRe-"] {
        let title = String(prefix.dropLast())
        cases.append(
          Case(
            title:
              "\(title): secure origin: Should set 'Secure;Path=/;domain=\(Self.crossSiteHost)'",
            prefix: prefix, params: "Secure;SameSite=None;Path=/;domain=\(Self.crossSiteHost)",
            origin: crossSite, shouldExist: true))
      }
    }

    let file = isSecurePage ? "__secure.header.https.html" : "__secure.header.html"
    try await check(cases, upstreamFile: "cookies/prefix/\(file)")
  }

  private func check(_ cases: [Case], upstreamFile: String) async throws {
    var outcomes: [Outcome] = []
    for (index, testCase) in cases.enumerated() {
      let exists = try await run(testCase, value: "bar\(index + 1)")
      outcomes.append(
        Outcome(name: Suite.escaped(testCase.title), passed: exists == testCase.shouldExist))
    }
    try Ratchet(
      name: WPTNotRunYetTests.row, suite: "wpt", path: upstreamFile,
      upstreamTotal: try WPTNotRunYetTests.upstreamTotal(of: upstreamFile)
    ).check(outcomes)
  }

  /// Whether `list.py` receives the cookie after `set.py` sets it.
  private func run(_ testCase: Case, value: String) async throws -> Bool {
    let store = InMemoryCookieStore(clock: ManualClock())
    let status: SameSiteStatus =
      testCase.origin.contains(Self.crossSiteHost) ? .crossSite : .sameSite
    let name = testCase.prefix + "prefixtestcookie"
    let setURL = WebURL("\(testCase.origin)/cookies/resources/set.py")!
    try await store.receive(
      setCookie: "\(name)=\(value);\(testCase.params)",
      for: CookieRequest(url: setURL, sameSiteStatus: status))

    let listURL = WebURL("\(testCase.origin)/cookies/resources/list.py")!
    let header = try await store.cookieString(
      for: CookieRequest(url: listURL, sameSiteStatus: status))
    return header.components(separatedBy: "; ").contains("\(name)=\(value)")
  }
}
