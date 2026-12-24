import Cookies
import Testing
import WebURL

@testable import CookiesTestSupport

/// Ported from web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`:
/// `cookies/prefix/document-cookie.non-secure.html`, `__host.document-cookie.html`,
/// `__host.document-cookie.https.html`, `__secure.document-cookie.html`, and
/// `__secure.document-cookie.https.html`. Each builds its cases in a loop over extra
/// attributes, as here, and runs them as `set_prefixed_cookie_via_dom_test` in
/// `cookies/resources/cookie-helper.sub.js` does (the first file has its own copy):
/// `document.cookie = "<name>=<value>;<params>"` in the test page, then the cookie must (or must
/// not) be in `document.cookie` and in the `Cookie` header of a credentialed `fetch` of
/// `/cookies/resources/list.py`. The page is at `web-platform.test`.
struct WPTPrefixDocumentCookieTests {
  struct Case {
    var title: String
    var prefix: String
    var params: String
    var exists = false
  }

  static let host = "web-platform.test"

  @Test func nonSecure() async throws {
    var cases = [
      Case(
        title: "No prefix, root path, no special behavior", prefix: "", params: "path=/",
        exists: true),
      Case(
        title: "No prefix, domain, no special behavior", prefix: "",
        params: "path=/;domain=\(Self.host)", exists: true),
    ]
    let extras = ["", "domain=\(Self.host)", "MaxAge=10", "HttpOnly"]
    for extra in extras {
      for (title, prefix) in [("__Secure", "__Secure-"), ("__SeCuRe", "__SeCuRe-")] {
        cases.append(
          Case(
            title: "\(title): Non-secure origin: 'Path=/;\(extra)'", prefix: prefix,
            params: "Path=/;\(extra)"))
      }
      for (title, prefix) in [("__Secure", "__Secure-"), ("__SeCuRe", "__SeCuRe-")] {
        let params = "Secure; Path=/;\(extra)"
        cases.append(
          Case(title: "\(title): Non-secure origin: '\(params)'", prefix: prefix, params: params))
      }
    }
    for extra in extras {
      for (title, prefix) in [("__Host", "__Host-"), ("__HoSt", "__HoSt-")] {
        cases.append(
          Case(
            title: "\(title): Non-secure origin: 'Path=/; \(extra)'", prefix: prefix,
            params: "Path=/;\(extra)"))
      }
      for (title, prefix) in [("__Host", "__Host-"), ("__HoSt", "__HoSt-")] {
        cases.append(
          Case(
            title: "\(title): Non-secure origin: 'Secure; Path=/; \(extra)'", prefix: prefix,
            params: "Secure; Path=/;\(extra)"))
      }
    }
    let listPath = "Path=/cookies/resources/list.py;Secure"
    cases.append(
      Case(title: "__Host: Non-secure origin: '\(listPath)'", prefix: "__Secure-", params: listPath)
    )
    try await check(
      cases, page: "http://\(Self.host)/cookies/prefix/document-cookie.non-secure.html")
  }

  @Test(arguments: [false, true])
  func hostPrefix(isSecurePage: Bool) async throws {
    let label = isSecurePage ? "Secure origin: " : "Non-secure origin: "
    let negative = isSecurePage ? "Does not set " : ""
    let extras =
      isSecurePage ? ["", "MaxAge=10"] : ["", "domain=\(Self.host)", "MaxAge=10", "HttpOnly"]
    let prefixes = [("__Host", "__Host-"), ("__HoSt", "__HoSt-")]
    var cases: [Case] = []
    for extra in extras {
      for (title, prefix) in prefixes {
        let params = "Path=/;\(extra)"
        cases.append(
          Case(title: "\(title): \(label)\(negative)'\(params)'", prefix: prefix, params: params))
      }
      for (title, prefix) in prefixes {
        let params = "Secure; Path=/;\(extra)"
        let action = isSecurePage ? "Does set " : ""
        cases.append(
          Case(
            title: "\(title): \(label)\(action)'\(params)'", prefix: prefix, params: params,
            exists: isSecurePage))
      }
      guard isSecurePage else { continue }

      for (title, prefix) in prefixes {
        let params = "Secure; Path=/; Domain=\(Self.host); \(extra)"
        cases.append(
          Case(title: "\(title): \(label)\(negative)'\(params)'", prefix: prefix, params: params))
      }
    }
    for (title, prefix) in prefixes {
      let params = "Secure; Path=/cookies/resources/list.py"
      cases.append(
        Case(title: "\(title): \(label)\(negative)'\(params)'", prefix: prefix, params: params))
    }
    let file = isSecurePage ? "__host.document-cookie.https.html" : "__host.document-cookie.html"
    try await check(cases, page: Self.page(file, isSecure: isSecurePage))
  }

  @Test(arguments: [false, true])
  func securePrefix(isSecurePage: Bool) async throws {
    let label = isSecurePage ? "Secure origin" : "Non-secure origin"
    let prefixes = [("__Secure", "__Secure-"), ("__SeCuRe", "__SeCuRe-")]
    var cases: [Case] = []
    for extra in ["", "MaxAge=10", "domain=\(Self.host)"] {
      for (title, prefix) in prefixes {
        let params = "Path=/;\(extra)"
        cases.append(
          Case(
            title: "\(title): \(label): Should not set '\(params)'", prefix: prefix, params: params)
        )
      }
      for (title, prefix) in prefixes {
        let params = "Secure; Path=/;\(extra)"
        let action = isSecurePage ? "Should set" : "Should not set"
        cases.append(
          Case(
            title: "\(title): \(label): \(action) '\(params)'", prefix: prefix, params: params,
            exists: isSecurePage))
      }
    }
    let file =
      isSecurePage ? "__secure.document-cookie.https.html" : "__secure.document-cookie.html"
    try await check(cases, page: Self.page(file, isSecure: isSecurePage))
  }

  static func page(_ file: String, isSecure: Bool) -> String {
    "\(isSecure ? "https" : "http")://\(host)/cookies/prefix/\(file)"
  }

  private func check(_ cases: [Case], page: String) async throws {
    let pageURL = WebURL(page)!
    let upstreamFile = String(pageURL.path.serialized.dropFirst())
    var outcomes: [Outcome] = []
    for (index, testCase) in cases.enumerated() {
      let (inDocument, viaHTTP) = try await run(testCase, value: "foo\(index + 1)", page: pageURL)
      let passed = inDocument == testCase.exists && viaHTTP == testCase.exists
      outcomes.append(Outcome(name: Suite.escaped(testCase.title), passed: passed))
    }
    try Ratchet(
      name: WPTNotRunYetTests.row, suite: "wpt", path: upstreamFile,
      upstreamTotal: try WPTNotRunYetTests.upstreamTotal(of: upstreamFile)
    ).check(outcomes)
  }

  /// Whether the cookie is in `document.cookie`, and in the `Cookie` header `list.py` gets.
  private func run(_ testCase: Case, value: String, page: WebURL) async throws -> (Bool, Bool) {
    let store = InMemoryCookieStore(clock: ManualClock())
    let script = CookieRequest(url: page, sameSiteStatus: .sameSite, api: .nonHTTP)
    let cookie = "\(testCase.prefix)prefixtestcookie=\(value)"
    try await store.receive(setCookie: "\(cookie);\(testCase.params)", for: script)
    let inDocument = try await store.cookieString(for: script)
    let listURL = WebURL("\(page.origin.serialized)/cookies/resources/list.py")!
    let header = try await store.cookieString(
      for: CookieRequest(url: listURL, sameSiteStatus: .sameSite))
    return (Self.has(cookie, in: inDocument), Self.has(cookie, in: header))
  }

  /// `cookieStringHasCookie`: `name=value` as a whole entry of the string.
  static func has(_ cookie: String, in cookieString: String) -> Bool {
    cookieString.components(separatedBy: "; ").contains(cookie)
  }
}
