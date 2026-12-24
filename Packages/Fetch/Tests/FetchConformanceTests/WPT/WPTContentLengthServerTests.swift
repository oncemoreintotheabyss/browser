import Testing
import WPTPageFetching

@testable import Fetch

/// web-platform-tests' `fetch/content-length/` files that fetch from wptserve, ported from
/// their scripts at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78:
/// `api-and-duplicate-headers.any.js` (its `XMLHttpRequest` subtest is XHR's) and
/// `too-long.window.js`.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTContentLengthServerTests {
  static func page(_ file: String) throws -> WPTPage {
    try WPTPage("/fetch/content-length/\(file).html", server: try #require(WPTServer.current))
  }

  /// Identical duplicate `Content-Length` lines are one length; the values are combined.
  @Test func duplicateHeaders() async throws {
    let page = try Self.page("api-and-duplicate-headers.any")
    let response = await page.fetch(
      try #require(page.request("resources/identical-duplicates.asis")))
    let body = (try? await response.body?.allBytes()) ?? []
    let passed =
      response.statusMessage == "BLAH" && response.headerList.get("test") == "x, x"
      && response.headerList.get("content-type") == "text/plain, text/plain"
      && response.headerList.get("content-length") == "6, 6"
      && body == Array("Test.\n".utf8)
    try Ratchet(upstreamPath: "wpt/fetch/content-length/api-and-duplicate-headers.any.js")
      .check([("fetch() and duplicate Content-Length/Content-Type headers", passed)])
  }

  /// A body shorter than its `Content-Length` fails when it is read, not before.
  @Test func tooLong() async throws {
    let page = try Self.page("too-long.window")
    let url = "resources/content-length.py?length=Content-Length%3A%2050"
    let response = await page.fetch(try #require(page.request(url)))
    var readFailed = false
    do { _ = try await response.body?.allBytes() } catch { readFailed = true }
    try Ratchet(upstreamPath: "wpt/fetch/content-length/too-long.window.js")
      .check([
        (
          "Content-Length header value of network response exceeds response body",
          !response.isNetworkError && readFailed
        )
      ])
  }
}
