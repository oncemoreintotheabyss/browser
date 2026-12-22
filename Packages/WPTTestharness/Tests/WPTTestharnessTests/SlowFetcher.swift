import ScriptEngineInterface

/// A fetcher that answers each request as `PathEchoFetcher` does, but only after one and a
/// half seconds of real time, as a slow network would: longer than a page's script can take
/// under load, so a page's clock that counted the wait could not pass for one that did not.
@MainActor
final class SlowFetcher: ResourceFetching {
  private let echo = PathEchoFetcher()

  func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    let response = fetchSynchronously(request)
    Task { @MainActor in
      try? await Task.sleep(for: .milliseconds(1500))
      completion(response)
    }
  }

  func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    echo.fetchSynchronously(request)
  }
}
