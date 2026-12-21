import ScriptEngineInterface

/// A test page's streamed fetch in flight (`WPTPageFetcher.fetchStreaming`): cancelling it
/// cancels the task that waits for `Fetcher`'s response, or, once the page has the response,
/// its body.
@MainActor
final class WPTStreamedFetch: ResourceFetchCancelling {
  /// The task that fetches and answers.
  var task: Task<Void, Never>?

  /// The body the page was answered with.
  var body: WPTStreamedBody?

  func cancel() {
    task?.cancel()
    body?.cancel()
  }
}
