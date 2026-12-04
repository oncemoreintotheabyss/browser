import Foundation

/// "Remove excess cookies" (RFC 6265bis, draft-ietf-httpbis-rfc6265bis-22,
/// 5.7): run after a cookie is stored, when its domain or the whole store
/// holds more cookies than the limits allow.
///
/// Cookies go in the draft's priority order: expired ones; then, from a
/// domain over its limit, those not secure-only, then any; then any in the
/// store. Within a priority, the earliest last-access-time goes first.
struct ExcessCookieRemoval {
  var limits: CookieStoreLimits

  func removeExcess(after cookie: Cookie, in table: some CookieTable, now: Date) throws {
    try table.removeExpired(at: now)

    let domainCookies = try table.cookies(inDomains: [cookie.domain])
    let domainExcess = domainCookies.count - limits.cookiesPerDomain
    if domainExcess > 0 {
      let byAccess = domainCookies.sorted(by: Self.isAccessedBefore)
      let notSecure = byAccess.filter { !$0.isSecureOnly }
      let secure = byAccess.filter(\.isSecureOnly)
      try table.remove((notSecure + secure).prefix(domainExcess).map(\.key))
    }

    let excess = try table.count() - limits.cookies
    if excess > 0 {
      let byAccess = try table.allCookies().sorted(by: Self.isAccessedBefore)
      try table.remove(byAccess.prefix(excess).map(\.key))
    }
  }

  /// Earlier last-access-time first; for equal ones, earlier creation-time,
  /// so the order does not depend on how the table returned them.
  private static func isAccessedBefore(_ left: Cookie, _ right: Cookie) -> Bool {
    (left.lastAccessTime, left.creationTime) < (right.lastAccessTime, right.creationTime)
  }
}
