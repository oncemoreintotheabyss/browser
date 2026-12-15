/// The cookie a script sets through the Cookie Store API: the `CookieInit` dictionary, the
/// arguments of "set a cookie". Names, values, domains, and paths are scalar value strings, as
/// scripts hold them, not the byte strings of the rest of this package.
/// https://cookiestore.spec.whatwg.org/#dictdef-cookieinit
public struct CookieInit: Sendable, Hashable {
  public var name: String
  public var value: String

  /// When the cookie expires, in milliseconds since 1 January 1970 UTC: a
  /// `DOMHighResTimeStamp`. Nil for none.
  public var expires: Double?

  /// The `Domain` attribute, or nil for a host-only cookie.
  public var domain: String?

  /// The `Path` attribute; empty for the default path of the URL.
  public var path: String

  /// `.strict`, `.lax`, or `.none`.
  public var sameSite: SameSite

  /// Kept for the API's sake: this package does not partition cookies.
  public var partitioned: Bool

  /// The `Max-Age` attribute, in seconds, or nil for none.
  public var maxAge: Int64?

  public init(
    name: String,
    value: String,
    expires: Double? = nil,
    domain: String? = nil,
    path: String = "/",
    sameSite: SameSite = .strict,
    partitioned: Bool = false,
    maxAge: Int64? = nil
  ) {
    self.name = name
    self.value = value
    self.expires = expires
    self.domain = domain
    self.path = path
    self.sameSite = sameSite
    self.partitioned = partitioned
    self.maxAge = maxAge
  }
}
