/// How many cookies a store keeps before it removes excess cookies
/// (RFC 6265bis, draft-ietf-httpbis-rfc6265bis-22, 5.7). The draft leaves
/// the numbers to the user agent and gives 50 and 3000 as examples; the
/// defaults are Chrome's and Firefox's 180 per domain, and 3000 in all.
public struct CookieStoreLimits: Sendable, Hashable {
  /// The most cookies that may share a domain field.
  public var cookiesPerDomain: Int

  /// The most cookies the store keeps.
  public var cookies: Int

  public init(cookiesPerDomain: Int = 180, cookies: Int = 3000) {
    self.cookiesPerDomain = cookiesPerDomain
    self.cookies = cookies
  }
}
