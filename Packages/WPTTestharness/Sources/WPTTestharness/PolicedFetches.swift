import ScriptEngineInterface

/// The requests the page's window makes, and the navigations of its iframes, checked against
/// its Content Security Policy before they go to the page's fetches: a blocked one is answered
/// with a network error, as a task, and its violations are reported at the document. The
/// requests a frame's document makes are not checked: they are that document's, not the page's.
///
/// https://fetch.spec.whatwg.org/#main-fetch
@MainActor
final class PolicedFetches: ResourceFetching {
  private let checking: any RequestPolicyChecking
  private let fetches: PageFetches

  /// The page's host, which has this as its fetcher.
  weak var host: DocumentHost?

  init(checking: any RequestPolicyChecking, fetches: PageFetches) {
    self.checking = checking
    self.fetches = fetches
  }

  func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    guard allows(request) else {
      fetches.answered(fetches.startWaiting(), owner: nil) { completion(nil) }
      return
    }
    fetches.fetch(request, completion: completion)
  }

  func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    allows(request) ? fetches.fetchSynchronously(request) : nil
  }

  func fetchStreaming(
    _ request: ResourceRequest,
    completion: @escaping @MainActor (StreamedResourceResponse?) -> Void
  ) -> any ResourceFetchCancelling {
    guard allows(request) else {
      let fetch = PageStreamedFetch(fetches: fetches)
      fetches.answered(fetches.startWaiting(), owner: ObjectIdentifier(fetch)) { completion(nil) }
      return fetch
    }
    return fetches.fetchStreaming(request, completion: completion)
  }

  func blocksAsMixedContent(_ url: String) -> Bool { fetches.blocksAsMixedContent(url) }

  private func allows(_ request: ResourceRequest) -> Bool {
    guard let host, let document = host.document,
      request.client == nil || request.client == host.resourceClient
    else { return true }
    let check = checking.request(request, document: document, in: host.tree.dom)
    if !check.violations.isEmpty { host.violationReporting?.report(check.violations) }
    return !check.isBlocked
  }
}
