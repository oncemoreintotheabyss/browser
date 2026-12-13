import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/basic/status.h2.any.js`, ported from its script at commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78: from a page served over HTTP/2, wptserve's
/// `xhr/resources/status.py` answers each status, and HTTP/2 has no reason phrase.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTStatusH2Tests {
  @Test func statusTextOverH2() async throws {
    let server = try #require(WPTServer.current)
    let page = try WPTPage("/fetch/api/basic/status.h2.any.html", server: server, scheme: "h2")
    var outcomes: [(name: String, passed: Bool)] = []
    for status in [200, 210, 400, 404, 410, 500, 502] {
      let request = try #require(page.request("/xhr/resources/status.py?code=\(status)"))
      let response = await page.fetch(request)
      outcomes.append(
        (
          "statusText over H2 for status \(status) should be the empty string",
          response.status == status && response.statusMessage.isEmpty
        ))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/status.h2.any.js").check(outcomes)
  }
}
