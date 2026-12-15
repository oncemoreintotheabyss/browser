/// A `CookieStoreGetOptions` dictionary; `get(name)` passes only `name`.
public struct CookieStoreQuery: Sendable, Hashable {
  public var name: String?
  public var url: String?

  public init(name: String? = nil, url: String? = nil) {
    self.name = name
    self.url = url
  }
}
