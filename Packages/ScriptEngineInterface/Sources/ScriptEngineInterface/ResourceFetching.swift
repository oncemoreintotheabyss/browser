/// Where a window realm's `fetch()` sends its requests: the page's Fetch.
///
/// The engine makes the request as the `Request` constructor does and hands it over as
/// plain data; the page fetches it (CORS, redirects, cookies, and the cache are its) and
/// answers with the response, which the engine wraps in a `Response`. The page calls
/// `completion` once, as a task of its event loop, with nil for a network error.
///
/// https://fetch.spec.whatwg.org/#fetch-method
@MainActor
public protocol ResourceFetching: AnyObject {
  /// Fetches `request` and calls `completion` with the response, or nil for a network error.
  func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void)

  /// Fetches `request` and returns the response, or nil for a network error, before
  /// returning: what a synchronous `XMLHttpRequest` waits on. The page's event loop runs no
  /// task meanwhile.
  ///
  /// https://xhr.spec.whatwg.org/#synchronous-flag
  func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse?

  /// Fetches `request` and calls `completion` once, as a task, with the response's head and
  /// its body to read as it arrives, or nil for a network error; returns the fetch, for the
  /// engine to cancel when the request's signal aborts.
  ///
  /// A page that only answers whole bodies need not implement it: the default answers
  /// through ``fetch(_:completion:)``, with the body as one piece, and its cancel drops the
  /// answer when it comes.
  func fetchStreaming(
    _ request: ResourceRequest,
    completion: @escaping @MainActor (StreamedResourceResponse?) -> Void
  ) -> any ResourceFetchCancelling

  /// Whether the page blocks a request to `url` as mixed content, before it goes out: what
  /// `navigator.sendBeacon()` asks so it can return false, as Chromium's does.
  ///
  /// A page that blocks no mixed content need not implement it: the default blocks nothing.
  ///
  /// https://w3c.github.io/webappsec-mixed-content/#should-block-fetch
  func blocksAsMixedContent(_ url: String) -> Bool
}

extension ResourceFetching {
  public func blocksAsMixedContent(_ url: String) -> Bool {
    false
  }

  public func fetchStreaming(
    _ request: ResourceRequest,
    completion: @escaping @MainActor (StreamedResourceResponse?) -> Void
  ) -> any ResourceFetchCancelling {
    let fetch = WholeBodyFetch(completion: completion)
    self.fetch(request) { fetch.answer($0) }
    return fetch
  }
}
