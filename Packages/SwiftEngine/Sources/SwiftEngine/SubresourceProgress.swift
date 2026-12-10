import Fetch
import Synchronization

/// Fetches a page's subresources through another fetcher, counting them as they start and
/// finish, and reports the share of those started that have finished each time one does. More
/// fetches start as stylesheets are read (their imports), so the share can fall back; the page
/// keeps only what moves it forward.
final class SubresourceProgress: SubresourceFetching {
  private struct Counts {
    var started = 0
    var finished = 0
  }

  private let fetcher: any SubresourceFetching
  private let report: @Sendable (Double) -> Void
  private let counts = Mutex(Counts())

  init(fetching fetcher: any SubresourceFetching, report: @escaping @Sendable (Double) -> Void) {
    self.fetcher = fetcher
    self.report = report
  }

  func fetch(_ request: Request) async -> Response {
    counts.withLock { $0.started += 1 }
    let response = await fetcher.fetch(request)
    let fraction = counts.withLock { counts in
      counts.finished += 1
      return Double(counts.finished) / Double(counts.started)
    }
    report(fraction)
    return response
  }
}
