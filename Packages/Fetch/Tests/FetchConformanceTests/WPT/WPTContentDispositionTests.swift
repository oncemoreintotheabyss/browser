import Foundation
import Testing
import WPTPageFetching

@testable import Fetch

/// web-platform-tests' `fetch/content-disposition/` files, ported from
/// `resources/multiple-content-disposition.js` at commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78: over HTTP/1.1 (`*-duplicates.asis`) and over
/// HTTP/2 (`multiple-content-disposition.h2.py`, from a page served over HTTP/2), against
/// wptserve.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTContentDispositionTests {
  static let cases = [
    ("identical", ["attachment; filename=\"a.txt\"", "attachment; filename=\"a.txt\""]),
    ("differing", ["inline; filename=\"a.txt\"", "attachment; filename=\"b.txt\""]),
  ]

  @Test func http1() async throws {
    let page = try WPTPage(
      "/fetch/content-disposition/multiple-content-disposition.tentative.any.html",
      server: try #require(WPTServer.current))
    let outcomes = try await Self.outcomes(page, protocol: "HTTP/1.1") { name, _ in
      "resources/\(name)-duplicates.asis"
    }
    try Ratchet(
      upstreamPath: "wpt/fetch/content-disposition/multiple-content-disposition.tentative.any.js"
    ).check(outcomes)
  }

  @Test func http2() async throws {
    let page = try WPTPage(
      "/fetch/content-disposition/multiple-content-disposition.tentative.h2.html",
      server: try #require(WPTServer.current), scheme: "h2")
    let outcomes = try await Self.outcomes(page, protocol: "HTTP/2") { _, values in
      let query = values.map { "value=" + Self.formEncoded($0) }.joined(separator: "&")
      return "resources/multiple-content-disposition.h2.py?\(query)"
    }
    try Ratchet(
      upstreamPath:
        "wpt/fetch/content-disposition/multiple-content-disposition.tentative.h2.window.js"
    ).check(outcomes)
  }

  /// The two subtests of each case, fetching the URL `urlFor` gives for its name and values.
  static func outcomes(
    _ page: WPTPage, protocol: String, urlFor: (String, [String]) -> String
  ) async throws -> [(name: String, passed: Bool)] {
    var outcomes: [(name: String, passed: Bool)] = []
    for (name, values) in cases {
      let response = await page.fetch(try #require(page.request(urlFor(name, values))))
      let body = (try? await response.body?.allBytes()) ?? []
      outcomes.append(
        (
          "\(`protocol`): \(name) duplicate Content-Disposition headers are not a network error",
          response.status == 200 && body == Array("Test.\n".utf8)
        ))
      let combined = response.headerList.get("content-disposition")
      outcomes.append(
        (
          "\(`protocol`): \(name) duplicate Content-Disposition headers are combined",
          combined == values.joined(separator: ", ")
        ))
    }
    return outcomes
  }

  /// `value` as `URLSearchParams` serializes it (application/x-www-form-urlencoded).
  static func formEncoded(_ value: String) -> String {
    value.utf8.map { byte in
      if byte == 0x20 { return "+" }
      let isKept =
        (0x30...0x39).contains(byte) || (0x41...0x5A).contains(byte)
        || (0x61...0x7A).contains(byte) || "*-._".utf8.contains(byte)
      return isKept ? String(Unicode.Scalar(byte)) : String(format: "%%%02X", byte)
    }.joined()
  }
}
