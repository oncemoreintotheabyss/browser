import Cookies
import Foundation
import Testing

/// Ported from web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`:
/// `cookies/path/non-ascii-path-attribute.https.window.js` and
/// `cookies/path/match-segment-boundaries.https.window.js`. Each case sets one cookie through
/// `/cookies/resources/cookie.py` from a page at `https://web-platform.test`, then reads its value
/// from the `Cookie` header of a `fetch` of `/cookies/path/resources/echo.py` (the target) or of
/// `/cookies/resources/list.py` (the default path of a cookie set through `cookie.py`).
///
/// In the first file, wptserve percent-decodes the query into bytes and `cookie.py` sends them
/// unchanged, so "ZZ" in a cookie string stands for raw bytes, here written into the
/// isomorphic string the store receives.
struct WPTPathAttributeTests {
  private enum Expectation: Equatable {
    case value(String)
    case present
    case missing
    case unchecked

    func isMet(by value: String?) -> Bool {
      switch self {
      case .value(let expected): value == expected
      case .present: value != nil
      case .missing: value == nil
      case .unchecked: true
      }
    }
  }

  private struct Case {
    var title: String
    var cookie: String
    var rawBytes: [UInt8] = []
    var atTarget = Expectation.missing
    var atDefaultPath = Expectation.unchecked
  }

  private static let directory = "/cookies/path/resources"
  private static let target = "\(directory)/echo.py"
  private static let chinese: [UInt8] = [0xE4, 0xB8, 0xAD]

  private static let nonASCIICases = [
    Case(
      title: "A later Path attribute overrides an earlier one",
      cookie: "non-ascii-path-later=1; Path=\(directory)/nomatch; Path=\(directory)",
      atTarget: .value("1")),
    Case(
      title: "A non-ASCII byte in the value is not a parse failure",
      cookie: "non-ascii-path-value=ZZ; Path=\(directory)", rawBytes: chinese, atTarget: .present),
    Case(
      title: "A non-ASCII Path attribute followed by a valid one is not a parse failure",
      cookie: "non-ascii-path-losing=1; Path=\(directory)/zzZZ; Path=\(directory)",
      rawBytes: chinese, atTarget: .value("1")),
    Case(
      title: "A non-ASCII byte in the winning Path attribute is a parse failure",
      cookie: "non-ascii-path-winning=1; Path=\(directory); Path=\(directory)/zzZZ",
      rawBytes: chinese),
    Case(
      title: "A Path attribute with non-ASCII bytes appended does not match that path",
      cookie: "non-ascii-path-appended=1; Path=\(directory)ZZ", rawBytes: chinese),
    Case(
      title: "A non-ASCII Path attribute does not fall back to the default path",
      cookie: "non-ascii-path-fallback=1; Path=\(directory)/zzZZ", rawBytes: chinese,
      atTarget: .unchecked, atDefaultPath: .missing),
    Case(
      title: "A lone non-ASCII byte in the winning Path attribute is a parse failure",
      cookie: "non-ascii-path-lone=1; Path=\(directory)/zzZZ", rawBytes: [0xB8],
      atDefaultPath: .missing),
  ]

  private static let segmentCases = [
    segment("A Path equal to the request path matches", "exact", target, sent: true),
    segment(
      "A Path that is a prefix ending at a segment boundary matches", "prefix", directory,
      sent: true),
    segment(
      "A Path that is a prefix ending in a slash matches", "trailingslash", "\(directory)/",
      sent: true),
    segment(
      "A Path that is a prefix not ending at a segment boundary does not match", "midsegment",
      "\(directory)/echo", sent: false),
    segment(
      "A Path that is the request path followed by a slash does not match", "longerslash",
      "\(target)/", sent: false),
    segment(
      "A Path that is the request path followed by a segment does not match", "longersegment",
      "\(target)/sub", sent: false),
  ]

  private static func segment(_ title: String, _ suffix: String, _ path: String, sent: Bool)
    -> Case
  {
    Case(
      title: title, cookie: "segment-boundaries-\(suffix)=1; Path=\(path)",
      atTarget: sent ? .value("1") : .missing)
  }

  @Test func nonASCIIPathAttribute() async throws {
    try await check(
      Self.nonASCIICases, upstreamFile: "cookies/path/non-ascii-path-attribute.https.window.js")
  }

  @Test func matchSegmentBoundaries() async throws {
    try await check(
      Self.segmentCases, upstreamFile: "cookies/path/match-segment-boundaries.https.window.js")
  }

  private func check(_ cases: [Case], upstreamFile: String) async throws {
    var outcomes: [Outcome] = []
    let page = "https://web-platform.test/\(upstreamFile.replacing(".js", with: ".html"))"
    for testCase in cases {
      outcomes.append(
        Outcome(name: testCase.title, passed: try await run(testCase, page: WPTPage(page))))
    }
    try WPTNotRunYetTests.check(outcomes, upstreamFile: upstreamFile)
  }

  private func run(_ testCase: Case, page: WPTPage) async throws -> Bool {
    try await page.receive(
      bytes: [Self.withRawBytes(testCase.cookie, testCase.rawBytes)],
      from: "/cookies/resources/cookie.py?set=")
    let name = String(testCase.cookie.prefix { $0 != "=" })
    let atTarget = WPTPage.value(of: name, in: try await page.cookieHeader(for: Self.target))
    let atDefault = WPTPage.value(
      of: name, in: try await page.cookieHeader(for: "/cookies/resources/list.py"))
    return testCase.atTarget.isMet(by: atTarget) && testCase.atDefaultPath.isMet(by: atDefault)
  }

  /// The cookie's UTF-8 bytes, with the first "ZZ" replaced by `rawBytes`, as an isomorphic
  /// string.
  private static func withRawBytes(_ cookie: String, _ rawBytes: [UInt8]) -> String {
    let isomorphic = WPTPage.isomorphic(cookie)
    guard !rawBytes.isEmpty, let range = isomorphic.range(of: "ZZ") else { return isomorphic }

    var raw = ""
    raw.unicodeScalars.append(contentsOf: rawBytes.map { Unicode.Scalar($0) })
    return isomorphic.replacingCharacters(in: range, with: raw)
  }
}
