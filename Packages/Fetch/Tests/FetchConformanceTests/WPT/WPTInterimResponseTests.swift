import Testing
import WPTPageFetching

@testable import Fetch

/// web-platform-tests' `fetch/security/1xx-response.any.js`, ported from its script at commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78, against wptserve: a file served with a 1xx status
/// and then the connection closed. An interim response is skipped, so the fetch fails for want
/// of a final one; 101 is taken as final, its body removed (whatwg/fetch#1397).
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTInterimResponseTests {
  @Test func interimResponses() async throws {
    let page = try WPTPage(
      "/fetch/security/1xx-response.any.html", server: try #require(WPTServer.current))
    var outcomes: [(name: String, passed: Bool)] = []
    for status in [100, 101, 103, 199] {
      let url = "/common/text-plain.txt?pipe=status(\(status))"
      let response = await page.fetch(try #require(page.request(url)))
      if status == 101 {
        let body = try? await response.body?.allBytes()
        let passed = response.status == 101 && (response.body == nil || body == [])
        outcomes.append(("Status(101) should be accepted, with removing body.", passed))
      } else {
        outcomes.append(("Status(\(status)) should be ignored.", response.isNetworkError))
      }
    }
    try Ratchet(upstreamPath: "wpt/fetch/security/1xx-response.any.js").check(outcomes)
  }
}
