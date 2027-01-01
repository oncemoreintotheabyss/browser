import ScriptEngineInterface
import Testing
import WPTPageFetching

@testable import FetchTestSupport

/// A cross-origin no-cors response is opaque: `fetch()` sees no body, status, or headers, but
/// the page's own request for an element, a `script` element's, reads the internal response's
/// (#2383, #3506).
@MainActor
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTPageFetcherOpaqueBodyTests {
  static let page = "http://web-platform.test:8000/fetch/corb/page.html"
  static let script = "http://www1.web-platform.test:8000/fetch/corb/resources/html-js-polyglot.js"

  static func response(destination: String) async throws -> ResourceResponse {
    let server = try #require(WPTServer.current)
    let fetcher = try WPTPageFetcher(
      pageURL: page, server: server, wptFolder: Fixtures.suites.appending(path: "wpt"))
    let url = script + "?pipe=header(Content-Type,text/javascript;charset=utf-16)"
    let request = ResourceRequest(url: url, mode: "no-cors", destination: destination)
    let response = await withCheckedContinuation { continuation in
      fetcher.fetch(request) { continuation.resume(returning: $0) }
    }
    #expect(response?.type == "opaque")
    return try #require(response)
  }

  static func contentType(_ response: ResourceResponse) -> String? {
    response.headers.first { $0.name.lowercased() == "content-type" }?.value
  }

  @Test func aScriptElementReadsTheInternalBody() async throws {
    let body = try await Self.response(destination: "script").body
    #expect(String(decoding: body, as: UTF8.self).contains("window['html-js-polyglot.js'] = true"))
  }

  @Test func aScriptElementReadsTheInternalStatusAndHeaders() async throws {
    let response = try await Self.response(destination: "script")
    #expect(response.status == 200)
    #expect(Self.contentType(response) == "text/javascript;charset=utf-16")
  }

  @Test func fetchSeesNoBodyStatusOrHeaders() async throws {
    let response = try await Self.response(destination: "")
    #expect(response.body == [])
    #expect(response.status == 0)
    #expect(response.headers == [])
  }
}
