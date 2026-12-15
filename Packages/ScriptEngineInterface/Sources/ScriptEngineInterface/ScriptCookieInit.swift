/// A `CookieInit` dictionary; `set(name, value)` leaves the rest at their defaults.
public struct ScriptCookieInit: Sendable, Hashable {
  public var name: String
  public var value: String
  /// Milliseconds since 1 January 1970 UTC, or nil.
  public var expires: Double?
  public var domain: String?
  public var path: String
  /// `"strict"`, `"lax"`, or `"none"`: a `CookieSameSite` value.
  public var sameSite: String
  public var partitioned: Bool
  /// Seconds, or nil.
  public var maxAge: Int64?

  public init(
    name: String,
    value: String,
    expires: Double? = nil,
    domain: String? = nil,
    path: String = "/",
    sameSite: String = "strict",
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
