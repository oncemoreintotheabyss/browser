/// The retrieval algorithm of RFC 6265bis (draft-ietf-httpbis-rfc6265bis-22)
/// section 5.8.3: which cookies a request gets, in what order, and the
/// cookie-string they make.
struct CookieRetrieval {
  var publicSuffixList: PublicSuffixList

  /// Steps 1 to 4: the cookie-list, sorted.
  func cookies(for request: CookieRequest, in table: some CookieTable) throws -> [Cookie] {
    guard let host = CanonicalHost(request.url) else { return [] }

    let requestPath = CookiePath.requestPath(of: request.url)
    let isSecure = SecureConnection.isSecure(request.url)
    let cookies = try table.cookies(inDomains: host.cookieDomains).filter { cookie in
      matchesHost(cookie, host: host)
        && CookiePath.matches(requestPath: requestPath, cookiePath: cookie.path)
        && (!cookie.isSecureOnly || isSecure)
        && !(cookie.isHTTPOnly && request.api == .nonHTTP)
        && passesSameSite(cookie, request: request)
    }
    return cookies.sorted(by: Self.isOrderedBefore)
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
