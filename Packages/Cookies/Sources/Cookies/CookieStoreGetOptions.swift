/// The `CookieStoreGetOptions` dictionary of `get()` and `getAll()`: a name to match, and a URL
/// that must be the global's own.
/// https://cookiestore.spec.whatwg.org/#dictdef-cookiestoregetoptions
public struct CookieStoreGetOptions: Sendable, Hashable {
  public var name: String?
  public var url: String?

  public init(name: String? = nil, url: String? = nil) {
    self.name = name
    self.url = url
  }

  /// Whether neither member is present: the dictionary "is empty".
  public var isEmpty: Bool {
    name == nil && url == nil
  }
}
