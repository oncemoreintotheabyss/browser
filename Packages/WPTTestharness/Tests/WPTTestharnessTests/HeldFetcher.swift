import Foundation
import ScriptEngineInterface

/// A fetcher that holds each request's answer until the test gives it, in any order, as a
/// network whose responses race would: `answer(_:)` answers the request at that index with a
/// `200` whose body is its URL. A page's own scripts are the fixture files, answered at once.
@MainActor
final class HeldFetcher: ResourceFetching {
  private var completions: [@MainActor (ResourceResponse?) -> Void] = []
  private var urls: [String] = []
  private let files = FixtureFileFetcher(
    root: URL(filePath: #filePath)
      .deletingLastPathComponent().deletingLastPathComponent().appending(path: "Fixtures/wpt"))

  func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    completions.append(completion)
    urls.append(request.url)
  }

  func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    files.fetchSynchronously(request)
  }

  /// Answers the request made `index`th, counting from zero.
  func answer(_ index: Int) {
    let url = urls[index]
    completions[index](ResourceResponse(status: 200, body: Array(url.utf8), urlList: [url]))
  }
}
