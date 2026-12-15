import Foundation

/// The cookie algorithms run against one table: what every `CookieStore`
/// does, whatever keeps its cookies. Each store owns a table and a jar and
/// calls the jar from its own isolation, so each call is atomic.
struct CookieJar {
  var clock: any CookieClock
  var publicSuffixList: PublicSuffixList
  var limits: CookieStoreLimits

  /// Parses `setCookie` (5.6) and runs the storage model (5.7) on `table`.
  /// Returns the cookie stored, or nil when it was ignored.
  func receive(setCookie: String, for request: CookieRequest, in table: some CookieTable) throws
    -> Cookie?
  {
    let now = clock.now()
    let defaultPath = CookiePath.defaultPath(of: request.url)
    guard let parsed = SetCookie(parsing: setCookie, defaultPath: defaultPath, now: now) else {
      return nil
    }

    return try receive(parsed, for: request, at: now, in: table)
  }

  /// The Cookie Store API's "set a cookie": false when it returns failure. A cookie the
  /// storage model then ignores still counts as set, as that algorithm says.
  func set(_ cookie: CookieInit, for request: CookieRequest, in table: some CookieTable) throws
    -> Bool
  {
    let now = clock.now()
    let setting = ScriptCookieSetting(publicSuffixList: publicSuffixList)
    guard let parsed = setting.setCookie(cookie, url: request.url, now: now) else { return false }

    try receive(parsed, for: request, at: now, in: table)
    return true
  }

  /// Runs the storage model (5.7) on a parsed cookie, received at `now`. Returns the cookie
  /// stored, or nil when it was ignored.
  @discardableResult
  func receive(
    _ parsed: SetCookie, for request: CookieRequest, at now: Date, in table: some CookieTable
  ) throws -> Cookie? {
    let model = CookieStorageModel(publicSuffixList: publicSuffixList)
    guard var cookie = model.newCookie(from: parsed, request: request, now: now) else { return nil }

    return try table.transaction {
      try table.removeExpired(at: now)
      if !cookie.isSecureOnly, !SecureConnection.isSecure(request.url) {
        guard try !overlaysSecureCookie(cookie, in: table) else { return nil }
      }
      if let oldCookie = try table.cookie(withKey: cookie.key) {
        guard !(request.api == .nonHTTP && oldCookie.isHTTPOnly) else { return nil }
        cookie.creationTime = oldCookie.creationTime
      } else {
        cookie.creationTime = try uniqueCreationTime(now, in: table)
      }
      try table.insert(cookie)
      try ExcessCookieRemoval(limits: limits).removeExcess(after: cookie, in: table, now: now)
      try table.removeExpired(at: now)

      return try table.cookie(withKey: cookie.key)
    }
  }

  /// The cookie-string for a request (5.8.3), and the retrieved cookies'
  /// last-access-time set to now.
  func cookieString(for request: CookieRequest, in table: some CookieTable) throws -> String {
    let retrieval = CookieRetrieval(publicSuffixList: publicSuffixList)
    return retrieval.cookieString(try cookieList(for: request, in: table))
  }

  /// The cookie-list of a retrieval (5.8.3 steps 1 to 4), sorted, with each cookie's
  /// last-access-time set to now.
  func cookieList(for request: CookieRequest, in table: some CookieTable) throws -> [Cookie] {
    let now = clock.now()
    return try table.transaction {
      try table.removeExpired(at: now)
      let retrieval = CookieRetrieval(publicSuffixList: publicSuffixList)
      let cookies = try retrieval.cookies(for: request, in: table)
      try table.updateLastAccessTime(of: cookies.map(\.key), to: now)

      return cookies
    }
  }

  /// Every cookie that has not expired.
  func cookies(in table: some CookieTable) throws -> [Cookie] {
    let now = clock.now()
    return try table.transaction {
      try table.removeExpired(at: now)
      return try table.allCookies()
    }
  }

  /// Step 16: whether a non-secure cookie would overlay a secure one with
  /// the same name, a related domain, and a path the new one path-matches.
  private func overlaysSecureCookie(_ cookie: Cookie, in table: some CookieTable) throws -> Bool {
    try table.cookies(named: cookie.name).contains { existing in
      guard existing.isSecureOnly else { return false }

      let domainsMatch =
        DomainMatch.matches(
          existing.domain,
          domain: cookie.domain,
          stringIsIPAddress: DomainMatch.isIPAddress(existing.domain)
        )
        || DomainMatch.matches(
          cookie.domain,
          domain: existing.domain,
          stringIsIPAddress: DomainMatch.isIPAddress(cookie.domain)
        )
      return domainsMatch && CookiePath.matches(requestPath: cookie.path, cookiePath: existing.path)
    }
  }

  /// A creation-time after every one the table has seen, so that cookies
  /// set in the same instant keep the order they were set in when the
  /// retrieval algorithm sorts by creation-time (5.8.3 step 4).
  private func uniqueCreationTime(_ now: Date, in table: some CookieTable) throws -> Date {
    guard let latest = try table.latestCreationTime(), latest >= now else { return now }

    return latest.addingTimeInterval(0.000_001)
  }
}
