import Fetch
import Synchronization

/// Fetches a page's subresources through another fetcher, counting them, and reports the share
/// of those counted that have finished each time one does.
///
/// The fetches known before any starts (linked stylesheets, a `style` element's imports, images)
/// are counted up front with `expect(_:)`, because each starts in its own task: counted only
/// when they start, one that finished before the others began would be the whole of them. A
/// fetch found only by reading another (an imported stylesheet's import) goes through
/// `discovered` and is counted when it starts, so the share can fall back; the page keeps only
/// what moves it forward.
final class SubresourceProgress: SubresourceFetching {
  private struct Counts {
    var counted = 0
    var expectedNotStarted = 0
    var finished = 0
  }

  private let fetcher: any SubresourceFetching
  private let report: @Sendable (Double) -> Void
  private let counts = Mutex(Counts())

  init(fetching fetcher: any SubresourceFetching, report: @escaping @Sendable (Double) -> Void) {
    self.fetcher = fetcher
    self.report = report
  }

  /// Counts `count` fetches that will come through `fetch(_:)`, before they start.
  func expect(_ count: Int) {
    counts.withLock { counts in
      counts.counted += count
      counts.expectedNotStarted += count
    }
  }

  /// A fetch that was expected, or, past those, counted now.
  func fetch(_ request: Request) async -> Response {
    counts.withLock { counts in
      if counts.expectedNotStarted > 0 {
        counts.expectedNotStarted -= 1
      } else {
        counts.counted += 1
      }
    }
    return await finish(fetcher.fetch(request))
  }

  /// The fetcher for what is found only by reading what was fetched, counted as each starts.
  var discovered: any SubresourceFetching { Discovered(progress: self) }

  private func fetchDiscovered(_ request: Request) async -> Response {
    counts.withLock { $0.counted += 1 }
    return await finish(fetcher.fetch(request))
  }

  private func finish(_ response: Response) -> Response {
    let fraction = counts.withLock { counts in
      counts.finished += 1
      return min(1, Double(counts.finished) / Double(counts.counted))
    }
    report(fraction)
    return response
  }

  private struct Discovered: SubresourceFetching {
    let progress: SubresourceProgress

    func fetch(_ request: Request) async -> Response {
      await progress.fetchDiscovered(request)
    }
  }
}
