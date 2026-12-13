import Foundation
import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/redirect/redirect-location-escape.tentative.any.js`, ported
/// from its script at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78: a `Location` whose
/// bytes are not ASCII is resolved with those bytes percent-encoded, whether or not they are
/// UTF-8 (whatwg/fetch#883).
@Suite struct WPTRedirectLocationEscapeTests {
  /// One `redirectLocation(...)` call: the header's bytes, written one scalar per byte as
  /// upstream writes them, and the end of the URL the response should have.
  static let cases = [
    ("Redirect to escaped UTF-8", "top.txt?%E2%98%83%e2%98%83", "top.txt?%E2%98%83%e2%98%83"),
    ("Redirect to unescaped UTF-8", "top.txt?\u{E2}\u{98}\u{83}", "top.txt?%E2%98%83"),
    (
      "Redirect to escaped and unescaped UTF-8", "top.txt?\u{E2}\u{98}\u{83}%e2%98%83",
      "top.txt?%E2%98%83%e2%98%83"
    ),
    ("Escaping produces double-percent", "top.txt?%\u{E2}\u{98}\u{83}", "top.txt?%%E2%98%83"),
    ("Redirect to invalid UTF-8", "top.txt?\u{FF}", "top.txt?%FF"),
  ]

  @Test func redirectLocationEscape() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    for (name, location, suffix) in Self.cases {
      let page = WPTPage("/fetch/api/redirect/redirect-location-escape.tentative.any.html")
      let url = "../resources/redirect.py?simple=1&location=" + Self.escape(location)
      let response = await page.fetch(try #require(page.request(url)))
      let responseURL = response.url?.serialized(excludingFragment: true) ?? ""
      outcomes.append((name, !response.isNetworkError && responseURL.hasSuffix(suffix)))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/redirect/redirect-location-escape.tentative.any.js")
      .check(outcomes)
  }

  /// JavaScript's `escape()` for scalars up to U+00FF: `%XX` for each but the characters it
  /// leaves alone.
  static func escape(_ text: String) -> String {
    let unescaped = Set(
      "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789@*_+-./".unicodeScalars)
    return text.unicodeScalars.map { scalar in
      unescaped.contains(scalar)
        ? String(scalar) : "%" + String(format: "%02X", scalar.value)
    }.joined()
  }
}
