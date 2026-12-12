import Foundation

/// The storage model of RFC 6265bis (draft-ietf-httpbis-rfc6265bis-22)
/// section 5.7: what happens when the user agent "receives a cookie".
///
/// `newCookie` runs the steps that look only at the cookie and the request;
/// `store` runs the ones that look at the store (16, 23, 24). Every step
/// before 23 either continues or ignores the cookie, so running the store's
/// check (16) after the others gives the same result as the draft's order.
struct CookieStorageModel {
  var publicSuffixList: PublicSuffixList

  /// Steps 2 to 15 and 17 to 22: the cookie to store, or nil to ignore it.
  func newCookie(from setCookie: SetCookie, request: CookieRequest, now: Date) -> Cookie? {
    let name = setCookie.name
    let value = setCookie.value
    guard !(name.isEmpty && value.isEmpty) else { return nil }
    guard !name.containsControlOtherThanTab, !value.containsControlOtherThanTab else { return nil }
    guard name.count + value.count <= CookieLimits.nameAndValueOctets else { return nil }
    guard let host = CanonicalHost(request.url) else { return nil }
    guard let (domain, isHostOnly) = cookieDomain(setCookie.attributes, host: host) else {
      return nil
    }

    let attributes = setCookie.attributes
    let path = attributes.lastPath ?? CookiePath.defaultPath(of: request.url)
    let expiry = attributes.expiryTime
    let cookie = Cookie(
      name: IsomorphicString.string(name),
      value: IsomorphicString.string(value),
      expiryTime: expiry ?? .distantFuture,
      domain: domain,
      path: IsomorphicString.string(path),
      creationTime: now,
      lastAccessTime: now,
      isPersistent: expiry != nil,
      isHostOnly: isHostOnly,
      isSecureOnly: attributes.contains(.secure),
      isHTTPOnly: attributes.contains(.httpOnly),
      sameSite: attributes.lastSameSite ?? .default
    )
    guard isAllowed(cookie, request: request) else { return nil }
    guard
      hasValidPrefix(cookie, name: name, value: value, hasPath: attributes.hasExplicitPath)
    else {
      return nil
    }

    return cookie
  }

  /// Steps 7 to 10: the cookie's domain and host-only-flag, or nil to ignore
  /// the cookie.
  private func cookieDomain(
    _ attributes: [CookieAttribute],
    host: CanonicalHost
  ) -> (domain: String, isHostOnly: Bool)? {
    var domainAttribute = attributes.lastDomain ?? []
    guard domainAttribute.allSatisfy({ $0 <= 0x7F }) else { return nil }

    let domain = IsomorphicString.string(domainAttribute)
    if !domain.isEmpty, publicSuffixList.isPublicSuffix(domain) {
      guard domain == host.name else { return nil }
      domainAttribute = []
    }
    guard !domainAttribute.isEmpty else { return (host.name, true) }
    guard host.domainMatches(domain) else { return nil }

    return (domain, false)
  }

  /// Steps 13, 15, 18, and 19.
  private func isAllowed(_ cookie: Cookie, request: CookieRequest) -> Bool {
    if cookie.isSecureOnly, !SecureConnection.isSecure(request.url) {
      return false
    }
    if request.api == .nonHTTP, cookie.isHTTPOnly {
      return false
    }
    if cookie.sameSite == .none {
      return cookie.isSecureOnly
    }
    if request.api == .nonHTTP, request.sameSiteStatus == .crossSite {
      return false
    }
    return request.sameSiteStatus == .sameSite || request.isTopLevelNavigation
  }

  /// Steps 20 to 22: the `__Secure-` and `__Host-` prefixes, matched
  /// case-insensitively (5.4), with draft-ietf-httpbis-layered-cookies'
  /// `__Http-` and `__Host-Http-` (which starts with `__Host-`, so it meets
  /// both rules). `hasPath` is layered-cookies' "has-path": the last `Path`
  /// attribute's value is the path, not the default-path draft 22 puts in
  /// its place.
  private func hasValidPrefix(_ cookie: Cookie, name: [UInt8], value: [UInt8], hasPath: Bool)
    -> Bool
  {
    if name.hasPrefixIgnoringASCIICase("__Secure-"), !cookie.isSecureOnly {
      return false
    }
    if name.hasPrefixIgnoringASCIICase("__Host-"), !isHostPrefixCompatible(cookie, hasPath) {
      return false
    }
    if name.hasPrefixIgnoringASCIICase("__Http-")
      || name.hasPrefixIgnoringASCIICase("__Host-Http-"),
      !(cookie.isSecureOnly && cookie.isHTTPOnly)
    {
      return false
    }
    return !name.isEmpty || !Self.prefixes.contains { value.hasPrefixIgnoringASCIICase($0) }
  }

  private func isHostPrefixCompatible(_ cookie: Cookie, _ hasPath: Bool) -> Bool {
    cookie.isSecureOnly && cookie.isHostOnly && hasPath && cookie.path == "/"
  }

  /// The prefixes a nameless cookie's value may not start with.
  private static let prefixes = ["__Secure-", "__Host-", "__Http-"]
}

extension [CookieAttribute] {
  /// Step 6: the expiry-time of the last `Max-Age`, or else of the last
  /// `Expires`; nil for a session cookie.
  var expiryTime: Date? {
    let maxAge = last { if case .maxAge = $0 { true } else { false } }
    let expires = last { if case .expires = $0 { true } else { false } }
    switch maxAge ?? expires {
    case .maxAge(let time), .expires(let time): return time
    default: return nil
    }
  }

  /// Step 7: the value of the last `Domain` attribute.
  var lastDomain: [UInt8]? {
    reversed().lazy.compactMap { if case .domain(let domain) = $0 { domain } else { nil } }.first
  }

  /// Step 11: the value of the last `Path` attribute.
  var lastPath: [UInt8]? {
    reversed().lazy.compactMap { if case .path(let path, _) = $0 { path } else { nil } }.first
  }

  /// Whether the last `Path` attribute's value is its path ("has-path" in
  /// draft-ietf-httpbis-layered-cookies).
  var hasExplicitPath: Bool {
    reversed().lazy.compactMap { if case .path(_, let isExplicit) = $0 { isExplicit } else { nil } }
      .first ?? false
  }

  /// Step 17: the value of the last `SameSite` attribute.
  var lastSameSite: SameSite? {
    reversed().lazy.compactMap { if case .sameSite(let sameSite) = $0 { sameSite } else { nil } }
      .first
  }
}
