import ScriptEngineInterface

/// A streamed fetcher the test answers by hand: each fetch's completion and each body read's
/// completion waits until the test calls `answer` or `give`, and cancelling is recorded.
@MainActor
final class ScriptedStreamingFetcher: ResourceFetching {
  final class Fetch: ResourceFetchCancelling {
    var completion: (@MainActor (StreamedResourceResponse?) -> Void)?
    var isCancelled = false

    func cancel() {
      isCancelled = true
    }
  }

  final class Body: ResourceBodyReading {
    var reads: [@MainActor (ResourceBodyPiece) -> Void] = []
    var isCancelled = false

    func read(completion: @escaping @MainActor (ResourceBodyPiece) -> Void) {
      reads.append(completion)
    }

    func cancel() {
      isCancelled = true
    }

    /// Answers the oldest read.
    func give(_ piece: ResourceBodyPiece) {
      reads.removeFirst()(piece)
    }
  }

  var fetches: [Fetch] = []
  let body = Body()

  func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {}

  func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    nil
  }

  func fetchStreaming(
    _ request: ResourceRequest,
    completion: @escaping @MainActor (StreamedResourceResponse?) -> Void
  ) -> any ResourceFetchCancelling {
    let fetch = Fetch()
    fetch.completion = completion
    fetches.append(fetch)
    return fetch
  }

  /// Answers the oldest fetch with a `200` whose body is `body`.
  func answer() {
    let head = ResourceResponse(status: 200, urlList: ["https://example.org/"])
    fetches.removeFirst().completion?(StreamedResourceResponse(head: head, body: body))
  }
}
