import Testing
import WPTPageFetching

@testable import Fetch

/// web-platform-tests' `fetch/api/crashtests/huge-fetch.any.js`, ported from its script at
/// commit 81d7e265a21b36ca4e752e6359d2024d8fffba78, against wptserve's `huge-response.py`: an
/// 8 GB cacheable body, of which one chunk is read and the rest left unread for two seconds.
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"), .timeLimit(.minutes(1)))
struct WPTHugeFetchTests {
  @Test func hugeFetch() async throws {
    let server = try #require(WPTServer.current)
    let page = try WPTPage("/fetch/api/crashtests/huge-fetch.any.html", server: server)
    let request = try #require(page.request("../resources/huge-response.py"))
    let response = await page.fetch(request)
    var passed = false
    if case .stream(let stream) = response.body {
      var chunks = stream.makeAsyncIterator()
      let chunk = try await chunks.next()
      try await Task.sleep(for: .seconds(2))
      passed = chunk?.isEmpty == false
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/crashtests/huge-fetch.any.js").check([
      ("fetching a huge cacheable file but not reading it should not crash", passed)
    ])
  }
}
