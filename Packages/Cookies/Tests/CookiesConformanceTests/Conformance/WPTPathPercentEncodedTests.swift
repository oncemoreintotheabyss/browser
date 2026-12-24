import Cookies
import Foundation
import Testing

/// Ported from web-platform-tests at `81d7e265a21b36ca4e752e6359d2024d8fffba78`:
/// `cookies/path/match-percent-encoded.https.window.js`. Each case sets one cookie through
/// `/cookies/resources/cookie.py` from a page at `https://web-platform.test`, its Path under
/// `/cookies/path/resources/probe/` with "ZZ" standing for raw bytes, then reads
/// `document.cookie` in a frame at a percent-encoded path below it.
///
/// Upstream's service worker only synthesizes that frame's document; its last subtest,
/// unregistering the worker, is not ported.
struct WPTPathPercentEncodedTests {
  private struct Case {
    var title: String
    var pathSegment: String
    var rawBytes: [UInt8] = []
    var probeSegment: String
    var sent: Bool
  }

  private static let upstreamFile = "cookies/path/match-percent-encoded.https.window.js"
  private static let probeDirectory = "/cookies/path/resources/probe"
  private static let namePrefix = "match-percent-encoded-"

  private static let controls = [
    Case(
      title: "CONTROL a cookie for the probed path is visible in it", pathSegment: "zzx",
      probeSegment: "zzx", sent: true),
    Case(
      title: "CONTROL a cookie for a prefix of the probed path is visible in it", pathSegment: "",
      probeSegment: "zzx", sent: true),
  ]

  private static let cases = [
    Case(
      title: "a literal space does not match a percent-encoded space", pathSegment: "zzZZa",
      rawBytes: [0x20], probeSegment: "zz%20a", sent: false),
    Case(
      title: "a percent-encoded space matches a percent-encoded space", pathSegment: "zz%20a",
      probeSegment: "zz%20a", sent: true),
    Case(
      title: "a non-ASCII byte is not reachable at the percent-encoding of that byte",
      pathSegment: "zzZZ", rawBytes: [0xB8], probeSegment: "zz%B8", sent: false),
    Case(
      title:
        "a non-ASCII byte is not reachable at the percent-encoding of its isomorphic decoding",
      pathSegment: "zzZZ", rawBytes: [0xB8], probeSegment: "zz%C2%B8", sent: false),
    Case(
      title:
        "a multi-byte non-ASCII sequence is not reachable at the percent-encoding of those bytes",
      pathSegment: "zzZZ", rawBytes: [0xE4, 0xB8, 0xAD], probeSegment: "zz%E4%B8%AD", sent: false),
    Case(
      title: """
        a multi-byte non-ASCII sequence is not reachable at the percent-encoding of its \
        isomorphic decoding
        """,
      pathSegment: "zzZZ", rawBytes: [0xE4, 0xB8, 0xAD], probeSegment: "zz%C3%A4%C2%B8%C2%AD",
      sent: false),
    Case(
      title: "an already percent-encoded non-ASCII byte matches, being ASCII itself",
      pathSegment: "zz%C2%B8", probeSegment: "zz%C2%B8", sent: true),
  ]

  @Test func matchPercentEncoded() async throws {
    var outcomes: [Outcome] = []
    for (index, testCase) in Self.controls.enumerated() {
      let suffix = index == 0 ? "control" : "prefix"
      outcomes.append(
        Outcome(name: testCase.title, passed: try await run(testCase, suffix: suffix)))
    }
    for (index, testCase) in Self.cases.enumerated() {
      let passed = try await run(testCase, suffix: "case\(index)")
      outcomes.append(Outcome(name: "A Path attribute where \(testCase.title)", passed: passed))
    }
    try WPTNotRunYetTests.check(outcomes, upstreamFile: Self.upstreamFile)
  }

  private func run(_ testCase: Case, suffix: String) async throws -> Bool {
    let page = WPTPage(
      "https://web-platform.test/\(Self.upstreamFile.replacing(".js", with: ".html"))")
    let name = Self.namePrefix + suffix
    let cookie = "\(name)=1; Path=\(Self.probeDirectory)/\(testCase.pathSegment)"
    try await page.receive(
      bytes: [WPTPage.withRawBytes(cookie, testCase.rawBytes)],
      from: "/cookies/resources/cookie.py?set=")
    let frame = "\(Self.probeDirectory)/\(testCase.probeSegment)/probe.html"
    let value = WPTPage.value(of: name, in: try await page.documentCookie(in: frame))
    return value == (testCase.sent ? "1" : nil)
  }
}
