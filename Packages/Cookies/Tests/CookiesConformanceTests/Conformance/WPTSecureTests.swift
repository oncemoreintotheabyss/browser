import Cookies
import Testing

/// Ported from web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`: the four
/// `cookies/secure/set-from-*` files that set a `Secure` cookie through HTTP or
/// `document.cookie` (the `ws` and `wss` ones need a WebSocket server), and
/// `cookies/samesite-none-secure/cookies-without-samesite-must-be-secure.https.html`.
///
/// The `set-from-http` pages get their cookie from the `Set-Cookie` header of their own response
/// (a `.headers` file beside them). Every file then reads `document.cookie`, or the cookies a
/// `fetch` of `https://web-platform.test/cookies/resources/echo-json.py` (or `list.py`) carries.
struct WPTSecureTests {
  private static let echo = "https://web-platform.test/cookies/resources/echo-json.py"

  @Test(arguments: [false, true])
  func setFromHTTP(isSecurePage: Bool) async throws {
    let scheme = isSecurePage ? "https" : "http"
    let name = isSecurePage ? "secure_from_secure_http" : "secure_from_nonsecure_http"
    let file = "cookies/secure/set-from-http\(isSecurePage ? ".https" : "").sub.html"
    let page = WPTPage("\(scheme)://web-platform.test/\(file)")
    try await page.receive(["\(name)=1; Secure; Path=/"], from: page.url.serialized)
    let inDocument = WPTPage.value(of: name, in: try await page.documentCookie()) == "1"
    let sent = WPTPage.value(of: name, in: try await page.cookieHeader(for: Self.echo)) == "1"
    let outcomes =
      isSecurePage
      ? [
        Outcome(name: "'secure' cookie present in `document.cookie`", passed: inDocument),
        Outcome(name: "'secure' cookie sent in HTTP request", passed: sent),
      ]
      : [
        Outcome(name: "'secure' cookie not present in `document.cookie`", passed: !inDocument),
        Outcome(name: "'secure' cookie not sent in HTTP request", passed: !sent),
      ]
    try WPTNotRunYetTests.check(outcomes, upstreamFile: file)
  }

  /// Each test runs with the cookie cleared first, so each gets a fresh page and store.
  @Test(arguments: [false, true])
  func setFromDOM(isSecurePage: Bool) async throws {
    let scheme = isSecurePage ? "https" : "http"
    let name = isSecurePage ? "secure_from_secure_dom" : "secure_from_nonsecure_dom"
    let file = "cookies/secure/set-from-dom\(isSecurePage ? ".https" : "").sub.html"
    let cookie = "\(name)=1; secure; path=/"

    let first = WPTPage("\(scheme)://web-platform.test/\(file)")
    let original = try await first.documentCookie()
    try await first.setDocumentCookie(cookie)
    let afterSetting = try await first.documentCookie()

    let second = WPTPage("\(scheme)://web-platform.test/\(file)")
    try await second.setDocumentCookie(cookie)
    let inDocument = WPTPage.value(of: name, in: try await second.documentCookie()) == "1"
    let sent = WPTPage.value(of: name, in: try await second.cookieHeader(for: Self.echo)) == "1"

    let outcomes =
      isSecurePage
      ? [
        Outcome(
          name: "'secure' cookie visible in `document.cookie`",
          passed: WPTPage.value(of: name, in: afterSetting) == "1"),
        Outcome(name: "'secure' cookie visible in HTTP request", passed: inDocument && sent),
      ]
      : [
        Outcome(
          name: "'secure' cookie not set in `document.cookie`", passed: afterSetting == original),
        Outcome(name: "'secure' cookie not sent in HTTP request", passed: !sent),
      ]
    try WPTNotRunYetTests.check(outcomes, upstreamFile: file)
  }

  @Test func sameSiteNoneMustBeSecure() async throws {
    let origin = "https://web-platform.test"
    let file = "cookies/samesite-none-secure/cookies-without-samesite-must-be-secure.https.html"
    let page = WPTPage("\(origin)/\(file)")
    let value = "0.5"
    try await page.receive(
      [
        "samesite_none_insecure=\(value); SameSite=None; path=/",
        "samesite_none_secure=\(value); SameSite=None; Secure; path=/",
      ],
      from: "\(origin)/cookies/resources/setSameSiteNone.py?\(value)")
    let header = try await page.cookieHeader(for: "\(origin)/cookies/resources/list.py")
    let outcome = Outcome(
      name: "SameSite=None cookies are rejected unless the Secure attribute is set.",
      passed: WPTPage.value(of: "samesite_none_insecure", in: header) != value
        && WPTPage.value(of: "samesite_none_secure", in: header) == value)
    try WPTNotRunYetTests.check([outcome], upstreamFile: file)
  }
}
