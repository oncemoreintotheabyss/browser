/// A cookie store that reports the changes its calls make, for the Cookie Store API's
/// `change` events: each call that changes cookies, from HTTP or from script, sends its
/// changes as one batch to every stream `changes()` has handed out, before it returns.
///
/// https://cookiestore.spec.whatwg.org/#cookie-change
public protocol ObservableCookieStore: CookieStore {
  /// A new stream of the store's batches of changes, from now on.
  func changes() -> AsyncStream<[CookieChange]>

  /// Calls `observer` with each batch of changes, from now on until the observation goes
  /// away, before the call that made them returns: a caller that made a change knows it was
  /// told, where a stream's consumer runs later. The store is locked meanwhile, so
  /// `observer` must not call it, and it runs wherever the store does.
  func observeChanges(_ observer: @escaping @Sendable ([CookieChange]) -> Void)
    -> CookieChangeObservation
}
