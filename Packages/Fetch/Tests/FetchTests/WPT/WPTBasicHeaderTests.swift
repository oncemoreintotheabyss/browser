import Infra
import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/basic/request-headers-case.any.js`, ported from its script
/// at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78. The response it fetches is
/// `xhr/resources/`'s.
@Suite struct WPTBasicHeaderTests {
  /// `request-headers-case.any.js`: request headers whose names differ only in case are sent
  /// as one, under the first one's name.
  @Test func requestHeadersCase() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    for (first, second) in [
      ("THIS-is-A-test", "THIS-IS-A-TEST"), ("THIS-IS-A-TEST", "THIS-is-A-test"),
    ] {
      let page = WPTPage("/fetch/api/basic/request-headers-case.any.html")
      let requestInit = WPTRequestInit(headers: [(first, "1"), (second, "2")])
      let response = await page.fetch(
        try #require(page.request("/xhr/resources/echo-headers.py", requestInit)))
      let sent =
        page.network.requests.last?.headerList.filter {
          $0.name.isASCIICaseInsensitiveMatch(first)
        } ?? []
      let passed =
        !response.isNetworkError && sent.allSatisfy { $0.name == first }
        && sent.map(\.value).joined(separator: ", ") == "1, 2"
      outcomes.append(
        ("Multiple headers with the same name, different case (\(first) first)", passed))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/request-headers-case.any.js").check(outcomes)
  }
}
