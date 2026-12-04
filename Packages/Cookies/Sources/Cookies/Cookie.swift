public import Foundation

/// A stored cookie: the fields RFC 6265bis (draft-ietf-httpbis-rfc6265bis-22)
/// section 5.7 keeps for each one.
///
/// `name`, `value`, and `path` are bytes, carried as strings whose code
/// points are the bytes (U+0000 to U+00FF), as `Fetch` carries header
/// values. `domain` is a canonicalized host: ASCII, lowercase.
public struct Cookie: Sendable, Hashable {
  public var name: String
  public var value: String
  /// When the cookie expires. `Date.distantFuture` for a session cookie.
  public var expiryTime: Date
  public var domain: String
  public var path: String
  public var creationTime: Date
  public var lastAccessTime: Date
  /// Whether the cookie outlives the session: it had `Max-Age` or `Expires`.
  public var isPersistent: Bool
  /// Whether the cookie goes only to its domain exactly, not its subdomains:
  /// it had no `Domain` attribute.
  public var isHostOnly: Bool
  public var isSecureOnly: Bool
  public var isHTTPOnly: Bool
  public var sameSite: SameSite

  public init(
    name: String,
    value: String,
    expiryTime: Date,
    domain: String,
    path: String,
    creationTime: Date,
    lastAccessTime: Date,
    isPersistent: Bool,
    isHostOnly: Bool,
    isSecureOnly: Bool,
    isHTTPOnly: Bool,
    sameSite: SameSite
  ) {
    self.name = name
    self.value = value
    self.expiryTime = expiryTime
    self.domain = domain
    self.path = path
    self.creationTime = creationTime
    self.lastAccessTime = lastAccessTime
    self.isPersistent = isPersistent
    self.isHostOnly = isHostOnly
    self.isSecureOnly = isSecureOnly
    self.isHTTPOnly = isHTTPOnly
    self.sameSite = sameSite
  }

  /// What makes a cookie unique in a store: its name, domain, host-only
  /// flag, and path (5.7 step 23).
  var key: CookieKey {
    CookieKey(name: name, domain: domain, isHostOnly: isHostOnly, path: path)
  }

  /// Whether the cookie's expiry date is in the past at `now` (5.7).
  func isExpired(at now: Date) -> Bool {
    expiryTime < now
  }
}

/// The fields that identify a stored cookie (5.7 step 23).
struct CookieKey: Hashable {
  var name: String
  var domain: String
  var isHostOnly: Bool
  var path: String
}
