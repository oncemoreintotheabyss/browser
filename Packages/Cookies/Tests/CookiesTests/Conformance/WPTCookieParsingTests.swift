import Cookies
import Foundation
import Testing
import WebURL

/// Cases ported from web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78` (the commit
/// the repo's other packages pin), from the `httpCookieTest` calls of `cookies/name/name.html`,
/// `cookies/value/value.html`, `cookies/attributes/invalid.html`, and
/// `cookies/attributes/path.html`. Each fixture in `Tests/Fixtures/wpt/cookies/` lists a test's
/// name, its `Set-Cookie` values, the `document.cookie` it expects, and `defaultPath`.
///
/// The test does what `cookies/resources/cookie-test.js` does with a fresh store: a same-origin
/// `fetch` of `/cookies/resources/cookie.py?set=...` answers with the `Set-Cookie` headers, then
/// `document.cookie` is read in `/cookies/resources/echo-cookie.html` (`defaultPath`, the
/// default) or in the test page itself. Each `Set-Cookie` value is first read as an HTTP
/// response carries it (`SetCookieField`).
struct WPTCookieParsingTests {
  private struct Case: Decodable {
    var name: String
    var cookie: [String]
    var expected: String
    var defaultPath: Bool?
  }

  private static let origin = "http://web-platform.test"

  @Test(arguments: [
    "cookies/name/name.html",
    "cookies/value/value.html",
    "cookies/attributes/invalid.html",
    "cookies/attributes/max-age.html",
    "cookies/attributes/path.html",
  ])
  func parsing(upstreamFile: String) async throws {
    let data = try Data(contentsOf: Suite.fixture("wpt/\(upstreamFile).json"))
    let cases = try JSONDecoder().decode([Case].self, from: data)
    var outcomes: [Outcome] = []
    for testCase in cases {
      let page = WebURL("\(Self.origin)/\(upstreamFile)")!
      let actual = try await run(testCase, page: page)
      outcomes.append(
        Outcome(name: Suite.escaped(testCase.name), passed: actual == testCase.expected))
    }

    // `value.html`'s two size cases run, and are reported, in `WPTCookieSizeTests`.
    let elsewhere =
      upstreamFile == "cookies/value/value.html" ? WPTCookieSizeTests.valueCases.count : 0
    let upstreamTotal = try WPTNotRunYetTests.upstreamTotal(of: upstreamFile) - elsewhere
    try Ratchet(
      name: WPTNotRunYetTests.row, suite: "wpt", path: upstreamFile, upstreamTotal: upstreamTotal
    ).check(outcomes)
  }

  private func run(_ testCase: Case, page: WebURL) async throws -> String {
    let store = InMemoryCookieStore(clock: ManualClock())
    let setURL = WebURL("\(Self.origin)/cookies/resources/cookie.py?set=")!
    for header in testCase.cookie {
      let received = SetCookieField.received(header)
      try await store.receive(
        setCookie: received, for: CookieRequest(url: setURL, sameSiteStatus: .sameSite))
    }

    let readURL =
      testCase.defaultPath ?? true
      ? WebURL("\(Self.origin)/cookies/resources/echo-cookie.html")! : page
    let script = CookieRequest(url: readURL, sameSiteStatus: .sameSite, api: .nonHTTP)
    return try await store.cookieString(for: script)
  }
}
