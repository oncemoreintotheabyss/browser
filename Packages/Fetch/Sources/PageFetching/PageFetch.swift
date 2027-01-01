import ScriptEngineInterface

/// A page's streamed fetch in flight (`PageFetcher.fetchStreaming`): cancelling it
/// cancels the task that waits for `Fetcher`'s response, or, once the page has the response,
/// its body.
@MainActor
final class PageFetch: ResourceFetchCancelling {
  /// The task that fetches and answers.
  var task: Task<Void, Never>?

  /// The body the page was answered with.
  var body: PageResponseBody?

  func cancel() {
    task?.cancel()
    body?.cancel()
  }
}
