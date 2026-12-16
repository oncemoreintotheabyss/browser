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
}
