import Foundation
import Testing

@testable import Fetch

/// web-platform-tests' `mimesniff/mime-types/parsing.any.js`, the "(Request/Response)" subtests
/// whose input is not a header value: a code point above U+00FF, or NUL, LF, or CR. Each
/// expects `new Request("about:blank", {headers: [["Content-Type", input]]})` and
/// `new Response(null, {headers: ...})` to throw a `TypeError`, which is Fetch's header value
/// check. `MIMESniffing` runs the file's other "(Request/Response)" subtests and reports the
/// file's upstream total, so these count only themselves.
@Suite struct WPTMIMETypeParsingTests {
  static let upstreamFile = "mimesniff/mime-types/parsing.any.js"
  static let page = WPTPage("/mimesniff/mime-types/parsing.any.html")

  @Test func requestAndResponseThrow() throws {
    var outcomes: [(name: String, passed: Bool)] = []
    for fileName in ["mime-types.json", "generated-mime-types.json"] {
      for input in try Self.inputs(in: "mimesniff/mime-types/resources/\(fileName)")
      where Self.isHeaderValueError(input) {
        let headers = [(name: "Content-Type", value: input)]
        let request = Self.page.request("about:blank", WPTRequestInit(headers: headers))
        let response = WPTResponseInit.headerList(headers)
        let name = Ratchet.escaped(input) + " (Request/Response)"
        outcomes.append((name, request == nil && response == nil))
      }
    }
    try Ratchet(upstreamPath: "wpt/\(Self.upstreamFile)", upstreamTotal: outcomes.count)
      .check(outcomes)
  }

  /// The inputs of a data file's cases, skipping its headings.
  static func inputs(in path: String) throws -> [String] {
    let json = try JSONSerialization.jsonObject(with: Fixtures.wptData(path))
    let elements = try #require(json as? [Any])
    return elements.compactMap { ($0 as? [String: Any])?["input"] as? String }
  }

  /// What the file's `isByteCompatible` calls "incompatible" or "header-value-error": no
  /// leading or trailing HTTP whitespace, and a code point above U+00FF, or NUL, LF, or CR.
  static func isHeaderValueError(_ input: String) -> Bool {
    let whitespace: Set<Unicode.Scalar> = ["\t", "\n", "\r", " "]
    let scalars = input.unicodeScalars
    if let first = scalars.first, whitespace.contains(first) { return false }
    if let last = scalars.last, whitespace.contains(last) { return false }
    return scalars.contains { $0.value > 0xFF || ["\0", "\n", "\r"].contains($0) }
  }
}
