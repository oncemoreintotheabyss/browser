import ConformanceRunner
import Fetch
import HTTPCache
import Testing
import WebURL

/// web-platform-tests' `fetch/api/basic/conditional-get.any.js`, ported from its script at
/// commit 81d7e265a21b36ca4e752e6359d2024d8fffba78, through Fetch and `PrivateCache` against
/// `WPTConditionalGetServer`: a response with only an `ETag` is stored and revalidated, the
/// 304 surfacing as the stored 200 with the 304's header, until the page sends its own
/// `If-None-Match`. It reports in Fetch's "wpt fetch" row.
@Suite struct WPTConditionalGetTests {
  static let page = WebURL(
    "http://web-platform.test:8000/fetch/api/basic/conditional-get.any.html")!

  static func request(_ fetcher: Fetcher, ifNoneMatch: String? = nil) async -> Response {
    let url = WebURL("../resources/cache.py?v=0", base: page)!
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
    let fetcher = Fetcher(network: WPTConditionalGetServer(), httpCache: PrivateCache())
    let first = await Self.request(fetcher)
    let second = await Self.request(fetcher)
    let third = await Self.request(fetcher, ifNoneMatch: second.headerList.get("ETag"))
    let passed =
      first.status == 200 && first.headerList.get("X-HTTP-STATUS") == nil
      && second.status == 200 && second.headerList.get("X-HTTP-STATUS") == "304"
      && third.status == 304
    let outcome: Outcome =
      passed ? .pass : .fail(expected: "200, 200 from a 304, then 304", actual: "otherwise")
    try ConformanceRows.checkWPTFetch(
      "fetch/api/basic/conditional-get.any.js",
      [CaseResult(id: "Testing conditional GET with ETags", outcome: outcome)])
  }
}
