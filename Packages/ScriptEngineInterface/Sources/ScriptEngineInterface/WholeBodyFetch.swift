/// The default streamed fetch, over a page's whole-body ``ResourceFetching/fetch(_:completion:)``:
/// it answers with the head and the body as one piece, and once cancelled, answers nothing.
@MainActor
final class WholeBodyFetch: ResourceFetchCancelling {
  private var completion: (@MainActor (StreamedResourceResponse?) -> Void)?
  private var body: WholeResourceBody?

  init(completion: @escaping @MainActor (StreamedResourceResponse?) -> Void) {
    self.completion = completion
  }

  /// Hands the page's answer to the engine, unless the fetch was cancelled.
  func answer(_ response: ResourceResponse?) {
    guard let completion else { return }
    self.completion = nil
    guard var head = response else {
      completion(nil)
      return
    }
    let body = WholeResourceBody(bytes: head.body)
    self.body = body
    head.body = []
    completion(StreamedResourceResponse(head: head, body: body))
  }

  func cancel() {
    completion = nil
    body?.cancel()
  }
}
