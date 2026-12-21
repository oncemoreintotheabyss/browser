import ScriptEngineInterface

/// A page's streamed fetch, as `PageFetches` hands it to the engine: cancelling it cancels the
/// caller's fetch, gives up its pending answers, and drops those already queued, so an
/// aborted fetch of a body that never ends does not keep the page busy.
@MainActor
final class PageStreamedFetch: ResourceFetchCancelling {
  private weak var fetches: PageFetches?
  private var body: PageStreamedBody?
  private var isCancelled = false

  /// The caller's fetch.
  var inner: (any ResourceFetchCancelling)?

  /// The answer to the fetch itself, until it comes.
  var wait: PendingAnswer?

  init(fetches: PageFetches) {
    self.fetches = fetches
  }

  /// The response as the engine gets it, its body read through the page's tasks.
  func wrapping(
    _ response: StreamedResourceResponse, fetches: PageFetches
  ) -> StreamedResourceResponse {
    let body = PageStreamedBody(inner: response.body, fetches: fetches, owner: self)
    self.body = body
    if isCancelled { body.cancel() }
    return StreamedResourceResponse(head: response.head, body: body)
  }

  func cancel() {
    guard !isCancelled else { return }
    isCancelled = true
    inner?.cancel()
    if let wait { fetches?.stopWaiting(wait) }
    wait = nil
    fetches?.dropAnswers(of: ObjectIdentifier(self))
    body?.cancel()
  }
}
