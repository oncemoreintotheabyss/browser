import Foundation
import Testing
import WPTPageFetching

@testable import Fetch
@testable import FetchTestSupport

/// `fetch/content-type/response.window.js` at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78,
/// over its data, `resources/content-types.json`: the MIME type a body's blob gets from
/// `Content-Type` headers. The `fetch()` half fetches wptserve's `content-type.py` through
/// `Fetcher`; the `Request` and `Response` half appends each value to a header list. A blob's
/// type is "extract a MIME type" serialized, or empty on failure. The `<iframe>` half needs a
/// page and is not run.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTContentTypeTests {
  private struct Case: Decodable {
    var contentType: [String]
    var mimeType: String
  }

  @Test func response() async throws {
    let data = try Fixtures.wptData("fetch/content-type/resources/content-types.json")
    let cases = try JSONDecoder().decode([Case].self, from: data)
    var outcomes = [(name: "Loading JSON…", passed: true)]
    for testCase in cases {
      for isSingleHeader in [false, true] {
        let type = try await Self.fetchedBlobType(testCase.contentType, isSingleHeader)
        outcomes.append(
          (
            Self.name("fetch()", testCase.contentType, isSingleHeader),
            type == testCase.mimeType
          ))
      }
      var headerList = HeaderList()
      for value in testCase.contentType {
        headerList.append(name: "Content-Type", value: value)
      }
      let type = Self.blobType(Response(headerList: headerList))
      for constructor in ["Request", "Response"] {
        outcomes.append(
          (Self.name(constructor, testCase.contentType, true), type == testCase.mimeType))
      }
    }
    try Ratchet(upstreamPath: "wpt/fetch/content-type/response.window.js").check(outcomes)
  }

  /// `getDesc(...)`.
  static func name(_ type: String, _ input: [String], _ isSingleHeader: Bool) -> String {
    let headers = isSingleHeader ? "combined" : "separate"
    return Ratchet.escaped(
      "\(type): \(headers) response Content-Type: \(input.joined(separator: " "))")
  }

  static func blobType(_ response: Response) -> String {
    response.mimeType?.serialized ?? ""
  }

  /// `runFetchTest(...)`: the type of the blob of a `fetch()` of `content-type.py`.
  static func fetchedBlobType(_ values: [String], _ isSingleHeader: Bool) async throws -> String? {
    let page = try WPTPage(
      "/fetch/content-type/response.html", server: try #require(WPTServer.current))
    var url = "resources/content-type.py?"
    if isSingleHeader { url += "single_header&" }
    for value in values {
      url += "value=" + JavaScriptEscaping.encodeURIComponent(value) + "&"
    }
    let response = await page.fetch(try #require(page.request(url)))
    return response.isNetworkError ? nil : blobType(response)
  }
}
