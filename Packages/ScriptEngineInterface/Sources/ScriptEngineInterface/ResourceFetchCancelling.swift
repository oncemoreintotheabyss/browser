/// A streamed fetch in flight, which the engine cancels when the request's signal aborts.
///
/// https://fetch.spec.whatwg.org/#fetch-controller-abort
@MainActor
public protocol ResourceFetchCancelling: AnyObject {
  /// Aborts the fetch: the page stops it, closing its connection, and calls neither its
  /// completion nor, once it has answered, any read of its body from then on.
  func cancel()
}
