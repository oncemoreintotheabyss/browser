/// A cookie store that reports the changes its calls make, for the Cookie Store API's
/// `change` events: each call that changes cookies, from HTTP or from script, sends its
/// changes as one batch to every stream `changes()` has handed out, before it returns.
///
/// https://cookiestore.spec.whatwg.org/#cookie-change
public protocol ObservableCookieStore: CookieStore {
  /// A new stream of the store's batches of changes, from now on.
  func changes() -> AsyncStream<[CookieChange]>
}
