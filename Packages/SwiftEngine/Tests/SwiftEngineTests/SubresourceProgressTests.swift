import Fetch
import Synchronization
import Testing
import WebURL

@testable import SwiftEngine

/// A page's subresource fetches, counted as they start and finish, so its loading progress
/// moves as they land.
@Suite struct SubresourceProgressTests {
  static func request(_ name: String) -> Request {
    let page = WebURL("https://example.test/")!
    return Request.image(at: WebURL("https://example.test/\(name)")!, for: page)
  }

  /// Holds a request for `held.png` until `release()`; answers the rest at once.
  final class HoldingFetcher: SubresourceFetching {
    private let (released, release) = AsyncStream<Void>.makeStream()
    let isHolding = Mutex(false)

    func fetch(_ request: Request) async -> Response {
      if request.url.serialized.hasSuffix("held.png") {
        isHolding.withLock { $0 = true }
        for await _ in released { break }
      }
      return .networkError(NetworkError(.other, "not fetched"))
    }

    func letGo() {
      release.yield()
    }
  }

  @Test func reportsTheShareOfStartedFetchesThatHaveFinished() async throws {
    let fetcher = HoldingFetcher()
    let reports = Mutex<[Double]>([])
    let progress = SubresourceProgress(fetching: fetcher) { fraction in
      reports.withLock { $0.append(fraction) }
    }
    let held = Task { await progress.fetch(Self.request("held.png")) }
    while !fetcher.isHolding.withLock({ $0 }) { try await Task.sleep(for: .milliseconds(5)) }

    _ = await progress.fetch(Self.request("quick.png"))
    fetcher.letGo()
    _ = await held.value

    #expect(reports.withLock { $0 } == [0.5, 1])
  }

  @Test func fetchesStillGoThroughTheFetcherItWraps() async {
    let fetcher = RecordingSubresourceFetcher()
    let progress = SubresourceProgress(fetching: fetcher) { _ in }

    _ = await progress.fetch(Self.request("a.png"))

    #expect(fetcher.requests.map(\.url.serialized) == ["https://example.test/a.png"])
  }
}
