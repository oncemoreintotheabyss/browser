import ScriptEngineInterface

/// A fetcher that answers each request as `PathEchoFetcher` does, after moving its wall clock
/// on by one and a half seconds, as a slow network would take on that clock, with no real
/// time spent.
@MainActor
final class ClockedFetcher: ResourceFetching {
  private let echo = PathEchoFetcher()
  private let clock: ManualWallClock

  init(clock: ManualWallClock) {
    self.clock = clock
  }

  func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    let response = fetchSynchronously(request)
    Task { @MainActor [clock] in
      clock.move(by: .milliseconds(1500))
      completion(response)
    }
  }

  func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    echo.fetchSynchronously(request)
  }
}
