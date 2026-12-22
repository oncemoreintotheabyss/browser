import ScriptEngineInterface

/// The page's Fetch as a test drives it: it keeps each request and its completion until the
/// test answers it with `answer(_:with:)`.
@MainActor
final class ManualFetcher: ResourceFetching {
  private(set) var requests: [ResourceRequest] = []
  private var completions: [@MainActor (ResourceResponse?) -> Void] = []

  func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    requests.append(request)
    completions.append(completion)
  }

  /// What a synchronous request is answered with: nil, a network error, until a test sets it.
  var synchronousAnswer: ResourceResponse?

  func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    requests.append(request)
    completions.append { _ in }
    return synchronousAnswer
  }

  /// The URLs the page blocks as mixed content: none until a test sets them.
  var mixedContentURLs: Set<String> = []

  func blocksAsMixedContent(_ url: String) -> Bool {
    mixedContentURLs.contains(url)
  }

  /// Answers the request at `index` with `response`, or with a network error for nil.
  func answer(_ index: Int, with response: ResourceResponse?) {
    completions[index](response)
  }
}
