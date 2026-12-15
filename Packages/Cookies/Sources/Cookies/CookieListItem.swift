/// A cookie as the Cookie Store API shows it: its name and value, UTF-8 decoded.
/// https://cookiestore.spec.whatwg.org/#dictdef-cookielistitem
public struct CookieListItem: Sendable, Hashable {
  public var name: String
  public var value: String

  public init(name: String, value: String) {
    self.name = name
    self.value = value
  }
}
