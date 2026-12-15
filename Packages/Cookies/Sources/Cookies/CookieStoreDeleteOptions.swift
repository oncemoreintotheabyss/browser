/// The `CookieStoreDeleteOptions` dictionary of `delete()`.
/// https://cookiestore.spec.whatwg.org/#dictdef-cookiestoredeleteoptions
public struct CookieStoreDeleteOptions: Sendable, Hashable {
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
