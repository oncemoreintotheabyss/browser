import ScriptEngineInterface

/// The requests one document's window makes, and the navigations of its iframes, checked
/// against its Content Security Policy before they go to the run's fetches: a blocked one is
/// answered with a network error, as a task, and its violations are reported at the document.
/// An about:blank document made in it shares its fetcher but is another client, whose
/// requests are not checked.
///
/// https://fetch.spec.whatwg.org/#main-fetch
@MainActor
final class PolicedFetches: ResourceFetching {
  private let checking: any RequestPolicyChecking
  private let fetches: PageFetches
  private let timers: any TimerScheduling

  /// The document's host, which has this as its fetcher.
  private weak var host: DocumentHost?

  init(
    checking: any RequestPolicyChecking, fetches: PageFetches, timers: any TimerScheduling,
    host: DocumentHost
  ) {
    self.checking = checking
    self.fetches = fetches
    self.timers = timers
    self.host = host
  }

  func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    guard allows(request) else {
      _ = BlockedFetch(timers: timers) { completion(nil) }
      return
    }
    fetches.fetch(request, completion: completion)
  }

  /// An iframe's navigation, checked like any request and answered in the frames' order; a
  /// blocked one has no place in it.
  func fetchInRequestOrder(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    guard allows(request) else {
      _ = BlockedFetch(timers: timers) { completion(nil) }
      return
    }
    fetches.fetchInRequestOrder(request, completion: completion)
  }

  func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    allows(request) ? fetches.fetchSynchronously(request) : nil
  }

  func fetchStreaming(
    _ request: ResourceRequest,
    completion: @escaping @MainActor (StreamedResourceResponse?) -> Void
  ) -> any ResourceFetchCancelling {
    guard allows(request) else {
      return BlockedFetch(timers: timers) { completion(nil) }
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
