import ScriptEngineInterface
import Testing
import WPTPageFetching

@testable import FetchTestSupport

/// A synchronous request blocks the main thread, but the page's streamed bodies go on being
/// read meanwhile, so the connections they hold free up for it (#2476).
@MainActor
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTPageFetcherSynchronousTests {
  static let page = "http://web-platform.test:8000/xhr/page.html"
  /// A body that comes in ten pieces, a tenth of a second apart.
  static let trickle = "http://web-platform.test:8000/xhr/resources/trickle.py?ms=100&count=10"
  static let text = "http://web-platform.test:8000/xhr/resources/folder.txt"

  @Test func aSynchronousRequestGetsAConnectionStreamedBodiesHeld() async throws {
    let server = try #require(WPTServer.current)
    let fetcher = try WPTPageFetcher(
      pageURL: Self.page, server: server, wptFolder: Fixtures.suites.appending(path: "wpt"))
    var fetches: [any ResourceFetchCancelling] = []
    // Six streamed responses, as many connections as one endpoint may have open.
    for _ in 1...6 {
      let response = await withCheckedContinuation { continuation in
        fetches.append(
          fetcher.fetchStreaming(ResourceRequest(url: Self.trickle)) {
            continuation.resume(returning: $0)
          })
      }
      #expect(response?.head.status == 200)
    }

    let answer = fetcher.fetchSynchronously(ResourceRequest(url: Self.text))

    #expect(answer?.status == 200)
    for fetch in fetches { fetch.cancel() }
  }
}
