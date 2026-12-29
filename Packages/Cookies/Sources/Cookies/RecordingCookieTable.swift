import Foundation

/// A table that passes every call to another and records the cookie changes they make, for
/// one call to the algorithms: a store wraps its table in one per call and reports the
/// changes once the call has made them all.
///
/// A cookie's last change is the one that counts: stored and then evicted is deleted, and a
/// cookie replaced by one with the same key is only the new one, changed.
///
/// https://cookiestore.spec.whatwg.org/#cookie-change
final class RecordingCookieTable<Base: CookieTable>: CookieTable {
  private let base: Base
  private var keys: [CookieKey] = []
  private var latest: [CookieKey: CookieChange] = [:]

  init(_ base: Base) {
    self.base = base
  }

  /// The changes so far, in the order each cookie first changed.
  var changes: [CookieChange] {
    keys.compactMap { latest[$0] }
  }

  func cookie(withKey key: CookieKey) throws -> Cookie? {
    try base.cookie(withKey: key)
  }

  func cookies(named name: String) throws -> [Cookie] {
    try base.cookies(named: name)
  }

  func cookies(inDomains domains: [String]) throws -> [Cookie] {
    try base.cookies(inDomains: domains)
  }

  func allCookies() throws -> [Cookie] {
    try base.allCookies()
  }

  func count() throws -> Int {
    try base.count()
  }

  func latestCreationTime() throws -> Date? {
    try base.latestCreationTime()
  }

  func insert(_ cookie: Cookie) throws {
    try base.insert(cookie)
    record(.changed, cookie)
  }

  func remove(_ keys: [CookieKey]) throws {
    let removed = try keys.compactMap { try base.cookie(withKey: $0) }
    try base.remove(keys)
    recordDeleted(removed)
  }

  func updateLastAccessTime(of keys: [CookieKey], to time: Date) throws {
    try base.updateLastAccessTime(of: keys, to: time)
  }

  @discardableResult
  func removeExpired(at now: Date) throws -> [Cookie] {
    recordDeleted(try base.removeExpired(at: now))
  }

  @discardableResult
  func removeSessionCookies() throws -> [Cookie] {
    recordDeleted(try base.removeSessionCookies())
  }

  @discardableResult
  func removeAll() throws -> [Cookie] {
    recordDeleted(try base.removeAll())
  }

  func transaction<Result>(_ body: () throws -> Result) throws -> Result {
    try base.transaction(body)
  }

  @discardableResult
  private func recordDeleted(_ cookies: [Cookie]) -> [Cookie] {
    for cookie in cookies {
      record(.deleted, cookie)
    }
    return cookies
  }

  private func record(_ kind: CookieChange.Kind, _ cookie: Cookie) {
    if latest[cookie.key] == nil { keys.append(cookie.key) }
    latest[cookie.key] = CookieChange(kind: kind, cookie: cookie)
  }
}
