import Cookies
import Testing
import WebURL

/// Ported from web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`:
/// `cookies/samesite/multiple-samesite-attributes.https.html`. Each case has the test page
/// (`https://web-platform.test`) fetch `/cookies/resources/setSameSiteMultiAttribute.py` from an
/// origin, then load an image from that origin, directly or through a redirect, and checks which
/// of the ten cookies the image request carries. The same-site status of the image request is
/// the one the case expects, supplied rather than worked out from the redirect chain.
///
/// The `Set-Cookie` values are the ones wptserve sends, not the ones the script's docstring
/// lists: `makeCookieHeader` takes the attributes as a Python dict, and a dict literal that names
/// `SameSite` twice keeps one entry holding the second value. So `samesite_unsupported_none` is
/// sent with `SameSite=None` alone, `samesite_none_unsupported` with `SameSite=Unsupported`
/// alone, and so on.
struct WPTSameSiteMultipleAttributesTests {
  private struct Case {
    var title: String
    var origin: String
    var expected: SameSiteStatus
  }

  private static let secure = "https://web-platform.test"
  private static let subdomain = "https://www1.web-platform.test"
  private static let crossSite = "https://not-web-platform.test"
  private static let value = "0.5"

  /// Each cookie the script sets, with the attributes wptserve sends, and whether the image
  /// request carries it when it is cross-site. Every one goes with a same-site request (the
  /// file's statuses are "strict" and cross-site; it has no "lax" case).
  private static let cookies: [(String, Bool)] = [
    ("samesite_unsupported=\(value); SameSite=Unsupported; path=/; Secure", false),
    ("samesite_unsupported_none=\(value); SameSite=None; path=/; Secure", true),
    ("samesite_unsupported_lax=\(value); SameSite=Lax; path=/", false),
    ("samesite_unsupported_strict=\(value); SameSite=Strict; path=/", false),
    ("samesite_none_unsupported=\(value); SameSite=Unsupported; path=/; Secure", false),
    ("samesite_lax_unsupported=\(value); SameSite=Unsupported; path=/; Secure", false),
    ("samesite_strict_unsupported=\(value); SameSite=Unsupported; path=/; Secure", false),
    ("samesite_lax_none=\(value); SameSite=None; path=/; Secure", true),
    ("samesite_lax_strict=\(value); SameSite=Strict; path=/", false),
    ("samesite_strict_lax=\(value); SameSite=Lax; path=/", false),
  ]

  private static let cases = [
    Case(title: "Same-host images are strictly same-site", origin: secure, expected: .sameSite),
    Case(
      title: "Subdomain images are strictly same-site", origin: subdomain, expected: .sameSite),
    Case(title: "Cross-site images are cross-site", origin: crossSite, expected: .crossSite),
    Case(
      title: "Same-host redirecting to same-host images are strictly same-site", origin: secure,
      expected: .sameSite),
    Case(
      title: "Subdomain redirecting to same-host images are strictly same-site", origin: secure,
      expected: .sameSite),
    Case(
      title: "Cross-site redirecting to same-host images are cross-site", origin: secure,
      expected: .crossSite),
    Case(
      title: "Same-host redirecting to subdomain images are strictly same-site", origin: subdomain,
      expected: .sameSite),
    Case(
      title: "Subdomain redirecting to subdomain images are strictly same-site", origin: subdomain,
      expected: .sameSite),
    Case(
      title: "Cross-site redirecting to subdomain images are cross-site", origin: subdomain,
      expected: .crossSite),
    Case(
      title: "Same-host redirecting to cross-site images are cross-site", origin: crossSite,
      expected: .crossSite),
    Case(
      title: "Subdomain redirecting to cross-site images are cross-site", origin: crossSite,
      expected: .crossSite),
    Case(
      title: "Cross-site redirecting to cross-site images are cross-site", origin: crossSite,
      expected: .crossSite),
  ]

  @Test func multipleAttributes() async throws {
    var outcomes: [Outcome] = []
    for testCase in Self.cases {
      outcomes.append(Outcome(name: testCase.title, passed: try await run(testCase)))
    }
    try WPTNotRunYetTests.check(
      outcomes, upstreamFile: "cookies/samesite/multiple-samesite-attributes.https.html")
  }

  private func run(_ testCase: Case) async throws -> Bool {
    let page = WPTPage("\(Self.secure)/cookies/samesite/multiple-samesite-attributes.https.html")
    try await page.receive(
      Self.cookies.map(\.0),
      from: "\(testCase.origin)/cookies/resources/setSameSiteMultiAttribute.py?\(Self.value)")
    let image = WebURL("\(testCase.origin)/cookies/resources/imgIfMatch.py")!
    let header = try await page.store.cookieString(
      for: CookieRequest(url: image, sameSiteStatus: testCase.expected))
    return Self.cookies.allSatisfy { cookie, isSentCrossSite in
      let name = String(cookie.prefix { $0 != "=" })
      let isPresent = WPTPage.value(of: name, in: header) == Self.value
      return isPresent == (testCase.expected == .sameSite || isSentCrossSite)
    }
  }
}
