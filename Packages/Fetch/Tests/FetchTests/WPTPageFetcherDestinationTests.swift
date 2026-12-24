import Foundation
import ScriptEngineInterface
import Testing
import WPTPageFetching

@testable import FetchTestSupport

/// A test page's request goes out with the destination the page gave it, which wptserve sees
/// as `Sec-Fetch-Dest` (#2365).
@MainActor
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTPageFetcherDestinationTests {
  // Only a potentially trustworthy URL gets `Sec-Fetch-*` headers.
  static let page = "https://web-platform.test:8443/fetch/metadata/page.html"
  static let echo = "https://web-platform.test:8443/fetch/metadata/resources/echo-as-json.py"

  static func echoedDestination(_ destination: String) async throws -> String? {
    let server = try #require(WPTServer.current)
    let fetcher = try WPTPageFetcher(
      pageURL: page, server: server, wptFolder: Fixtures.suites.appending(path: "wpt"))
    let request = ResourceRequest(url: echo, destination: destination)
    let response = await withCheckedContinuation { continuation in
      fetcher.fetch(request) { continuation.resume(returning: $0) }
    }
    let body = try #require(response?.body)
    let echoed = try JSONSerialization.jsonObject(with: Data(body)) as? [String: String]
    return echoed?["dest"]
  }

  @Test func aScriptsRequestGoesOutAsAScript() async throws {
    #expect(try await Self.echoedDestination("script") == "script")
  }

  @Test func aRequestWithoutADestinationGoesOutAsEmpty() async throws {
    #expect(try await Self.echoedDestination("") == "empty")
  }
}
