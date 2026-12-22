import ScriptEngineInterface

/// The page's Fetch as a test drives it, streaming: it keeps each fetch's completion, and
/// each read of the body it answers with, until the test answers them, and records cancels.
@MainActor
final class StreamingFetcher: ResourceFetching {
  final class Fetch: ResourceFetchCancelling {
    let request: ResourceRequest
    let body = Body()
    var completion: (@MainActor (StreamedResourceResponse?) -> Void)?
    var isCancelled = false

    init(request: ResourceRequest) {
      self.request = request
    }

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

    /// Answers the oldest read with `piece`.
    func give(_ piece: ResourceBodyPiece) {
      reads.removeFirst()(piece)
    }
  }

  private(set) var fetches: [Fetch] = []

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
    let fetch = Fetch(request: request)
    fetch.completion = completion
    fetches.append(fetch)
    return fetch
  }

  /// Answers the fetch at `index` with a `200` from its URL, its body read by the test.
  func answer(_ index: Int, type: String = "basic") {
    let fetch = fetches[index]
    let head = ResourceResponse(type: type, status: 200, urlList: [fetch.request.url])
    fetch.completion?(StreamedResourceResponse(head: head, body: fetch.body))
  }
}
