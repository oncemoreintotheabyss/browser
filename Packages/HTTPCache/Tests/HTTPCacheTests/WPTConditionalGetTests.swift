import ConformanceRunner
import Fetch
import Foundation
import HTTPCache
import Testing
import WebURL

/// web-platform-tests' `fetch/api/basic/conditional-get.any.js`, ported from its script at
/// commit 81d7e265a21b36ca4e752e6359d2024d8fffba78, through Fetch and `PrivateCache` against
/// wptserve's `fetch/api/resources/cache.py`: a response with only an `ETag` is stored and
/// revalidated, the 304 surfacing as the stored 200 with the 304's header, until the page
/// sends its own `If-None-Match`. It reports in Fetch's "wpt fetch" row.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTConditionalGetTests {
  static func request(
    _ fetcher: Fetcher, page: WebURL, cacheBuster: String, ifNoneMatch: String? = nil
  ) async throws -> Response {
    let url = try #require(WebURL("../resources/cache.py?v=\(cacheBuster)", base: page))
    var request = Request(url: url)
    request.mode = .cors
    request.origin = .origin(page.origin)
    request.referrer = .url(page)
    if let ifNoneMatch { request.headerList.append(name: "If-None-Match", value: ifNoneMatch) }
    let response = await fetcher.fetch(request)
    _ = try? await response.body?.allBytes()
    return response
  }

  @Test func conditionalGet() async throws {
    let server = try #require(WPTServer.current)
    let page = try server.url("http", path: "/fetch/api/basic/conditional-get.any.html")
    let fetcher = Fetcher(network: try server.network(), httpCache: PrivateCache())
    let cacheBuster = UUID().uuidString
    let first = try await Self.request(fetcher, page: page, cacheBuster: cacheBuster)
    let second = try await Self.request(fetcher, page: page, cacheBuster: cacheBuster)
    let third = try await Self.request(
      fetcher, page: page, cacheBuster: cacheBuster,
      ifNoneMatch: second.headerList.get("ETag"))
    let statuses = [first.status, second.status, third.status]
    let passed =
      statuses == [200, 200, 304] && first.headerList.get("X-HTTP-STATUS") == nil
      && second.headerList.get("X-HTTP-STATUS") == "304"
    let outcome: Outcome =
      passed
      ? .pass
      : .fail(expected: "200, 200 from a 304, then 304", actual: "statuses \(statuses)")
    try ConformanceRows.checkWPTFetch(
      "fetch/api/basic/conditional-get.any.js",
      [CaseResult(id: "Testing conditional GET with ETags", outcome: outcome)])
  }
}
