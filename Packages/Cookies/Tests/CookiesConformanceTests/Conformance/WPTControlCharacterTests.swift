import Cookies
import Testing
import WebURL

@testable import CookiesTestSupport

/// Ported from web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`:
/// `cookies/name/name-ctl.html`, `cookies/value/value-ctl.html`, and
/// `cookies/attributes/attributes-ctl.sub.html`. Each builds its cases in a loop over the
/// control characters of `getCtlCharacters()` in `cookies/resources/cookie-test.js` (U+0000 to
/// U+001F and U+007F), as here, and runs them with that file's `domCookieTest` (set
/// `document.cookie` in the test page, then read it there) or `httpCookieTest` (as
/// `WPTCookieParsingTests` runs it). The page is at `web-platform.test`.
struct WPTControlCharacterTests {
  struct Case {
    var name: String
    var cookie: String
    var expected: String
    var isHTTP = false
  }

  static let controls = Array(0x00...0x1F) + [0x7F]
  private static let origin = "http://web-platform.test"

  @Test func name() async throws {
    var cases: [Case] = []
    for code in Self.controls {
      let cookie = "test\(code)\(Self.character(code))name=\(code)"
      let accepted = code == 0x09
      let outcome = accepted ? "accepted" : "rejected"
      cases.append(
        Case(
          name: "Cookie with %x\(Self.hex(code)) in name is \(outcome) (DOM).", cookie: cookie,
          expected: accepted ? cookie : ""))
    }
    cases += Self.httpCases(in: "name") { code in
      "test\(code)\(Self.character(code))name=\(code)"
    }
    try await check(cases, upstreamFile: "cookies/name/name-ctl.html")
  }

  @Test func value() async throws {
    var cases: [Case] = []
    for code in Self.controls {
      let cookie = "test=\(code)\(Self.character(code))value"
      let accepted = code == 0x09
      let outcome = accepted ? "accepted" : "rejected"
      cases.append(
        Case(
          name: "Cookie with %x\(Self.hex(code)) in value is \(outcome) (DOM).", cookie: cookie,
          expected: accepted ? cookie : ""))
    }
    cases += Self.httpCases(in: "value") { code in
      "test=\(code)\(Self.character(code))value"
    }
    try await check(cases, upstreamFile: "cookies/value/value-ctl.html")
  }

  @Test func attributes() async throws {
    var cases: [Case] = []
    for code in Self.controls {
      for (cookie, subject) in WPTControlCharacterAttributes.cases(code: code) {
        cases.append(
          Case(
            name: "Cookie with %x\(Self.hex(code)) \(subject) is handled correctly.",
            cookie: cookie,
            expected: code == 0x09 ? String(cookie.prefix { $0 != ";" }) : ""))
      }
    }
    try await check(cases, upstreamFile: "cookies/attributes/attributes-ctl.sub.html")
  }

  /// The `httpCookieTest` half of `name-ctl.html` and `value-ctl.html`. Both files give
  /// U+0000, U+000A, and U+000D the same case, with a name in the name: RFC 9110 lets the
  /// server's HTTP layer reject the response or turn the character into a space, so the test
  /// also passes when the fetch fails.
  private static func httpCases(in part: String, cookie: (Int) -> String) -> [Case] {
    controls.map { code in
      switch code {
      case 0x09:
        let accepted = cookie(code)
        return Case(
          name: "Cookie with %x9 in \(part) is accepted (HTTP).", cookie: accepted,
          expected: accepted, isHTTP: true)
      case 0x00, 0x0A, 0x0D:
        return Case(
          name: "Cookie with %x\(hex(code)) in name is rejected or modified (HTTP).",
          cookie: "test\(code)\(character(code))name=\(code)", expected: "test\(code) name=\(code)",
          isHTTP: true)
      default:
        return Case(
          name: "Cookie with %x\(hex(code)) in \(part) is rejected (HTTP).", cookie: cookie(code),
          expected: "", isHTTP: true)
      }
    }
  }

  static func character(_ code: Int) -> String {
    String(Unicode.Scalar(UInt8(code)))
  }

  /// `code.toString(16)`: lowercase, without leading zeros.
  static func hex(_ code: Int) -> String {
    String(code, radix: 16)
  }

  /// Runs the cases and checks them. A case with an upstream erratum must fail as upstream
  /// states it, and its outcome is against the erratum's corrected value of what
  /// `document.cookie` reads.
  private func check(_ cases: [Case], upstreamFile: String) async throws {
    let page = WebURL("\(Self.origin)/\(upstreamFile)")!
    let ratchet = Ratchet(
      name: WPTNotRunYetTests.row, suite: "wpt", path: upstreamFile,
      upstreamTotal: try WPTNotRunYetTests.upstreamTotal(of: upstreamFile))
    var errata = try ratchet.errata()
    var outcomes: [Outcome] = []
    var corrected = 0
    for testCase in cases {
      let name = Suite.escaped(testCase.name)
      let actual =
        testCase.isHTTP ? try await http(testCase) : try await dom(testCase, page: page)
      guard let erratum = errata.removeValue(forKey: name) else {
        outcomes.append(Outcome(name: name, passed: actual == testCase.expected))
        continue
      }
      #expect(actual != testCase.expected, "\(name) passes as upstream states it")
      let expected = try #require(try erratum.corrected(as: String.self))
      outcomes.append(Outcome(name: name, passed: actual == expected))
      corrected += 1
    }
    #expect(errata.isEmpty, "Errata that name no case: \(errata.keys.sorted())")
    try ratchet.check(outcomes, errata: corrected)
  }

  /// `domCookieTest`: `document.cookie = cookie`, then `document.cookie`, in the test page.
  private func dom(_ testCase: Case, page: WebURL) async throws -> String {
    let store = InMemoryCookieStore(clock: ManualClock())
    let script = CookieRequest(url: page, sameSiteStatus: .sameSite, api: .nonHTTP)
    try await store.receive(setCookie: testCase.cookie, for: script)
    return try await store.cookieString(for: script)
  }

  /// `httpCookieTest` with its default path: `cookie.py` answers with the `Set-Cookie`, and
  /// `document.cookie` is read in `echo-cookie.html`.
  private func http(_ testCase: Case) async throws -> String {
    let store = InMemoryCookieStore(clock: ManualClock())
    let setURL = WebURL("\(Self.origin)/cookies/resources/cookie.py?set=")!
    let received = SetCookieField.received(testCase.cookie)
    try await store.receive(
      setCookie: received, for: CookieRequest(url: setURL, sameSiteStatus: .sameSite))
    let readURL = WebURL("\(Self.origin)/cookies/resources/echo-cookie.html")!
    return try await store.cookieString(
      for: CookieRequest(url: readURL, sameSiteStatus: .sameSite, api: .nonHTTP))
  }
}
