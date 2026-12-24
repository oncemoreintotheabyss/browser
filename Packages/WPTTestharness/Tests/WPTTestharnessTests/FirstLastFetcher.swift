import Foundation
import ScriptEngineInterface

/// A fetcher that serves fixture files as `FixtureFileFetcher` does, but answers a request
/// for a file whose name ends in `first.html` a fifth of a second of real time after the others, as a network
/// whose responses race would: a page that sends it first gets its answer last.
@MainActor
final class FirstLastFetcher: ResourceFetching {
  private let files: FixtureFileFetcher

  /// A fetcher serving the files under `root`.
  init(root: URL) {
    files = FixtureFileFetcher(root: root)
  }

  func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    let response = fetchSynchronously(request)
    let delay: Duration = request.url.hasSuffix("first.html") ? .milliseconds(200) : .zero
    Task { @MainActor in
      try? await Task.sleep(for: delay)
      completion(response)
    }
  }

  func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    files.fetchSynchronously(request)
  }
}
