import Testing
import WPTPageFetching

@testable import Fetch

/// web-platform-tests' `fetch/api/basic/stream-response.any.js`, ported from its script at
/// commit 81d7e265a21b36ca4e752e6359d2024d8fffba78, against wptserve's `trickle.py`, which
/// writes its body a line at a time: the body must arrive as a stream, two chunks of it read
/// before it ends.
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"), .timeLimit(.minutes(1)))
struct WPTStreamResponseTests {
  /// Whether the body of `trickle.py?query` can be read twice before it is done, the way the
  /// upstream `streamBody` reads it.
  static func streams(_ page: WPTPage, _ query: String) async throws -> Bool {
    let request = try #require(page.request("../resources/trickle.py?\(query)"))
    let response = await page.fetch(request)
    guard case .stream(let stream) = response.body else { return false }
    var chunks = stream.makeAsyncIterator()
    for _ in 0..<2 {
      guard let chunk = try await chunks.next(), !chunk.isEmpty else { return false }
    }
    return true
  }

  @Test func streamResponse() async throws {
    let server = try #require(WPTServer.current)
    let page = try WPTPage("/fetch/api/basic/stream-response.any.html", server: server)
    let outcomes = [
      (
        name: "Stream response's body when content-type is present",
        passed: try await Self.streams(page, "ms=30&count=100")
      ),
      (
        name: "Stream response's body when content-type is not present",
        passed: try await Self.streams(page, "ms=300&count=10&notype=true")
      ),
    ]
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/stream-response.any.js").check(outcomes)
  }
}
