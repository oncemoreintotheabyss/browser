/// A cookie change, as the Cookie Store API defines it: a cookie, and whether it was changed
/// or deleted. A store reports the changes each of its calls makes.
///
/// https://cookiestore.spec.whatwg.org/#cookie-change
public struct CookieChange: Equatable, Sendable {
  public enum Kind: Equatable, Sendable {
    /// Stored, and not evicted at once: a new cookie, or a new value or attribute.
    case changed

    /// Evicted or removed, or replaced by one evicted at once (one already expired, say).
    case deleted
  }

  public let kind: Kind

  /// The cookie as it was stored, or as it was when it was removed.
  public let cookie: Cookie

  public init(kind: Kind, cookie: Cookie) {
    self.kind = kind
    self.cookie = cookie
  }
}
