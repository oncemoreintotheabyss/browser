public import WebURL

/// A site, as HTML's "obtain a site" makes one from a tuple origin: the
/// scheme and the host's registrable domain (or the host itself, when it
/// has none). Two origins are same-site when their sites are equal.
/// https://html.spec.whatwg.org/multipage/browsers.html#obtain-a-site
///
/// An opaque origin's site is the origin itself, which only it is same-site
/// with; `WebURL.Origin` gives opaque origins no identity, so there is no
/// `Site` for one and the caller treats it as same-site with nothing else.
public struct Site: Sendable, Hashable {
  public let scheme: String
  /// The registrable domain, or the serialized host when there is none.
  public let host: String

  /// The site of `origin`, or nil for an opaque origin.
  public init?(_ origin: WebURL.Origin, publicSuffixList: PublicSuffixList = .bundled) {
    guard case .tuple(let scheme, let host, _) = origin else { return nil }

    self.scheme = scheme
    if case .domain(let domain) = host,
      let registrable = publicSuffixList.registrableDomain(of: domain)
    {
      self.host = registrable
    } else {
      self.host = host.serialized
    }
  }
}

extension SameSiteStatus {
  /// A request's same-site status (RFC 6265bis, draft-ietf-httpbis-rfc6265bis-22,
  /// 5.2), from its current URL and its client's "site for cookies".
  ///
  /// - Parameters:
  ///   - url: the request's current URL.
  ///   - siteForCookies: the client's "site for cookies" (5.2.1, 5.2.2), or
  ///     nil when the request has no client, which makes it same-site.
  ///
  /// A reload from the browser's interface (5.2 step 1) is same-site when
  /// the reloaded document was navigated to by a same-site request; the
  /// caller knows that and passes `.sameSite` itself.
  public init(
    url: WebURL,
    siteForCookies: WebURL.Origin?,
    publicSuffixList: PublicSuffixList = .bundled
  ) {
    guard let siteForCookies else {
      self = .sameSite
      return
    }
    let requestSite = Site(url.origin, publicSuffixList: publicSuffixList)
    let clientSite = Site(siteForCookies, publicSuffixList: publicSuffixList)
    self = requestSite != nil && requestSite == clientSite ? .sameSite : .crossSite
  }
}
