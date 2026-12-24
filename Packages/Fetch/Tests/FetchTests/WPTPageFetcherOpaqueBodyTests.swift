import ScriptEngineInterface
import Testing
import WPTPageFetching

@testable import FetchTestSupport

/// A cross-origin no-cors response is opaque: `fetch()` sees no body, but the page's own
/// request for an element, a `script` element's, reads the internal response's (#2383).
@MainActor
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTPageFetcherOpaqueBodyTests {
  static let page = "http://web-platform.test:8000/fetch/corb/page.html"
  static let script = "http://www1.web-platform.test:8000/fetch/corb/resources/html-js-polyglot.js"

  static func body(destination: String) async throws -> [UInt8]? {
    let server = try #require(WPTServer.current)
    let fetcher = try WPTPageFetcher(
      pageURL: page, server: server, wptFolder: Fixtures.suites.appending(path: "wpt"))
    let request = ResourceRequest(url: script, mode: "no-cors", destination: destination)
    let response = await withCheckedContinuation { continuation in
      fetcher.fetch(request) { continuation.resume(returning: $0) }
    }
    #expect(response?.type == "opaque")
    return response?.body
  }

  @Test func aScriptElementReadsTheInternalBody() async throws {
    let body = try #require(try await Self.body(destination: "script"))
    #expect(String(decoding: body, as: UTF8.self).contains("window['html-js-polyglot.js'] = true"))
  }

  @Test func fetchSeesNoBody() async throws {
    #expect(try await Self.body(destination: "") == [])
  }
}
