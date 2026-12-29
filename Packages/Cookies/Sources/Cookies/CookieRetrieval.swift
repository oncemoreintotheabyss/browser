/// The retrieval algorithm of RFC 6265bis (draft-ietf-httpbis-rfc6265bis-22)
/// section 5.8.3: which cookies a request gets, in what order, and the
/// cookie-string they make.
struct CookieRetrieval {
  var publicSuffixList: PublicSuffixList

  /// Steps 1 to 4: the cookie-list, sorted.
  func cookies(for request: CookieRequest, in table: some CookieTable) throws -> [Cookie] {
    guard let host = CanonicalHost(request.url) else { return [] }

    let cookies = try table.cookies(inDomains: host.cookieDomains).filter { cookie in
      retrieves(cookie, for: request, host: host)
    }
    return cookies.sorted(by: Self.isOrderedBefore)
  }

  /// Step 1: whether `cookie` meets the requirements for the cookie-list of `request`.
  func retrieves(_ cookie: Cookie, for request: CookieRequest) -> Bool {
    guard let host = CanonicalHost(request.url) else { return false }

    return retrieves(cookie, for: request, host: host)
  }

  private func retrieves(_ cookie: Cookie, for request: CookieRequest, host: CanonicalHost)
    -> Bool
  {
    let requestPath = CookiePath.requestPath(of: request.url)
    return matchesHost(cookie, host: host)
      && CookiePath.matches(requestPath: requestPath, cookiePath: cookie.path)
      && (!cookie.isSecureOnly || SecureConnection.isSecure(request.url))
      && !(cookie.isHTTPOnly && request.api == .nonHTTP)
      && passesSameSite(cookie, request: request)
  }

  /// Step 6: the cookies serialized as `name=value; name=value`.
  func cookieString(_ cookies: [Cookie]) -> String {
    cookies.map { cookie in
      (cookie.name.isEmpty ? "" : cookie.name + "=") + cookie.value
    }.joined(separator: "; ")
  }

  private func matchesHost(_ cookie: Cookie, host: CanonicalHost) -> Bool {
    guard !cookie.isHostOnly else { return host.name == cookie.domain }

    return host.domainMatches(cookie.domain) && !publicSuffixList.isPublicSuffix(cookie.domain)
  }

  /// A cookie whose same-site-flag is not "None" goes with a cross-site
  /// request only if it is "Lax" or "Default" and the request is a
  /// top-level HTTP request with a safe method.
  private func passesSameSite(_ cookie: Cookie, request: CookieRequest) -> Bool {
    guard cookie.sameSite != .none, request.sameSiteStatus == .crossSite else { return true }

    return request.api == .http
      && (cookie.sameSite == .lax || cookie.sameSite == .default)
      && request.usesSafeMethod
      && request.isTopLevelNavigation
  }

  /// Step 4: longer paths first, then earlier creation-times.
  private static func isOrderedBefore(_ left: Cookie, _ right: Cookie) -> Bool {
    let leftLength = left.path.unicodeScalars.count
    let rightLength = right.path.unicodeScalars.count
    guard leftLength == rightLength else { return leftLength > rightLength }

    return left.creationTime < right.creationTime
  }
}
