/// A `CookieStoreDeleteOptions` dictionary; `delete(name)` leaves the rest at their defaults.
public struct ScriptCookieDeletion: Sendable, Hashable {
  public var name: String
  public var domain: String?
  public var path: String
  public var partitioned: Bool

  public init(name: String, domain: String? = nil, path: String = "/", partitioned: Bool = false) {
    self.name = name
    self.domain = domain
    self.path = path
    self.partitioned = partitioned
  }
}
