import Cookies
import Testing
import WebURL

@testable import CookiesTestSupport

/// Ported from web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`:
/// `cookies/size/name-and-value.html`, whose cases are built by
/// `cookieStringWithNameAndValueLengths` in `cookies/resources/cookie-test.js`, and the two
/// size cases of `cookies/value/value.html`. They run as `WPTCookieParsingTests` runs
/// `httpCookieTest`, reading at the default path.
struct WPTCookieSizeTests {
  struct Case {
    var name: String
    var cookie: String
    var expected: String
  }

  /// `${"t".repeat(nameLength)}=${"1".repeat(valueLength)}`
  private static func cookie(_ nameLength: Int, _ valueLength: Int) -> String {
    String(repeating: "t", count: nameLength) + "=" + String(repeating: "1", count: valueLength)
  }

  private static let nameAndValueCases = [
    Case(
      name: "Set max-size cookie with largest possible name and value (4096 bytes)",
      cookie: cookie(2048, 2048), expected: cookie(2048, 2048)),
    Case(
      name: "Ignore cookie with name larger than 4096 and 1 byte value", cookie: cookie(4097, 1),
      expected: ""),
    Case(
      name: "Set max-size value-less cookie", cookie: cookie(4096, 0), expected: cookie(4096, 0)),
    Case(
      name: "Ignore value-less cookie with name larger than 4096 bytes", cookie: cookie(4097, 0),
      expected: ""),
    Case(
      name: "Set max-size cookie with largest possible value (4095 bytes)", cookie: cookie(1, 4095),
      expected: cookie(1, 4095)),
    Case(
      name: "Ignore named cookie (with non-zero length) and value larger than 4095 bytes",
      cookie: cookie(1, 4096), expected: ""),
    Case(
      name: "Ignore named cookie with length larger than 4095 bytes, and a non-zero value",
      cookie: cookie(4096, 1), expected: ""),
    Case(
      name: "Set max-size name-less cookie", cookie: cookie(0, 4096),
      expected: String(cookie(0, 4096).dropFirst())),
    Case(
      name: "Ignore name-less cookie with value larger than 4096 bytes", cookie: cookie(0, 4097),
      expected: ""),
    Case(
      name: "Ignore name-less cookie (without leading =) with value larger than 4096 bytes",
      cookie: String(cookie(0, 4097).dropFirst()), expected: ""),
    Case(
      name: "Set max-size cookie that also has an attribute",
      cookie: cookie(2048, 2048) + "; Max-Age:43110;", expected: cookie(2048, 2048)),
  ]

  static let valueCases = [
    Case(
      name: "Set cookie with large name + value ( = 4kb)",
      cookie: "test=11" + String(repeating: "a", count: 4090),
      expected: "test=11" + String(repeating: "a", count: 4090)),
    Case(
      name: "Ignore cookie with large name + value ( > 4kb)",
      cookie: "test=12" + String(repeating: "a", count: 4091), expected: ""),
  ]

  @Test func nameAndValue() async throws {
    let file = "cookies/size/name-and-value.html"
    try await check(
      Self.nameAndValueCases, upstreamFile: file,
      upstreamTotal: try WPTNotRunYetTests.upstreamTotal(of: file))
  }

  /// Part of `value.html`, whose other cases `WPTCookieParsingTests` runs: these count as many
  /// upstream tests as there are, and that file's count leaves them out.
  @Test func valueSizes() async throws {
    try await check(
      Self.valueCases, upstreamFile: "cookies/value/value.html (size)", upstreamTotal: nil)
  }

  private func check(_ cases: [Case], upstreamFile: String, upstreamTotal: Int?) async throws {
    var outcomes: [Outcome] = []
    for testCase in cases {
      let store = InMemoryCookieStore(clock: ManualClock())
      let setURL = WebURL("http://web-platform.test/cookies/resources/cookie.py?set=")!
      try await store.receive(
        setCookie: testCase.cookie, for: CookieRequest(url: setURL, sameSiteStatus: .sameSite))
      let readURL = WebURL("http://web-platform.test/cookies/resources/echo-cookie.html")!
      let actual = try await store.cookieString(
        for: CookieRequest(url: readURL, sameSiteStatus: .sameSite, api: .nonHTTP))
      outcomes.append(Outcome(name: testCase.name, passed: actual == testCase.expected))
    }
    try Ratchet(
      name: WPTNotRunYetTests.row, suite: "wpt", path: upstreamFile, upstreamTotal: upstreamTotal
    ).check(outcomes)
  }
}
