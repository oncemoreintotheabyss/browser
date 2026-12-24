import Testing
import WPTPageFetching

@testable import Fetch

/// web-platform-tests' `fetch/api/basic/error-after-response.any.js`, ported from its script
/// at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78, against wptserve's
/// `bad-chunk-encoding.py`, whose chunked body breaks after its first chunk: the response
/// arrives, its first chunk reads, and the next read throws. The upstream file checks both the
/// reader's `read()` and its `closed` promise, which are the same throw here.
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"), .timeLimit(.minutes(1)))
struct WPTErrorAfterResponseTests {
  /// Whether the first chunk is `TEST_CHUNK` and the read after it throws.
  static func failsAfterFirstChunk(_ page: WPTPage) async throws -> Bool {
    let request = try #require(page.request("../resources/bad-chunk-encoding.py?count=1"))
    let response = await page.fetch(request)
    guard case .stream(let stream) = response.body else { return false }
    var chunks = stream.makeAsyncIterator()
    guard try await chunks.next() == Array("TEST_CHUNK".utf8) else { return false }
    do {
      _ = try await chunks.next()
      return false
    } catch {
      return true
    }
  }

  @Test func errorAfterResponse() async throws {
    let server = try #require(WPTServer.current)
    let page = try WPTPage("/fetch/api/basic/error-after-response.any.html", server: server)
    let outcomes = [
      (
        name: "Response reader read() promise should reject after a network error happening "
          + "after resolving fetch promise",
        passed: try await Self.failsAfterFirstChunk(page)
      ),
      (
        name: "Response reader closed promise should reject after a network error happening "
          + "after resolving fetch promise",
        passed: try await Self.failsAfterFirstChunk(page)
      ),
    ]
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/error-after-response.any.js").check(outcomes)
  }
}
