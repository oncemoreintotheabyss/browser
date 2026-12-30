import Foundation

/// A table that passes every call to another and records the cookie changes they make, for
/// one call to the algorithms: a store wraps its table in one per call and reports the
/// changes once the call has made them all.
///
/// What counts is each cookie the call leaves against the one it found: a cookie replaced by
/// one with the same key is only the new one, changed; one replaced by its equal is no change,
/// whenever each was made; and one stored and then evicted is deleted when the call found one
/// there, and no change when it did not.
///
/// https://cookiestore.spec.whatwg.org/#cookie-change
final class RecordingCookieTable<Base: CookieTable>: CookieTable {
  private let base: Base
  private var keys: [CookieKey] = []
  private var latest: [CookieKey: CookieChange] = [:]

  /// The cookie the call found for each key it changed, for those there were.
  private var found: [CookieKey: Cookie] = [:]

  init(_ base: Base) {
    self.base = base
  }

  /// The changes so far, in the order each cookie first changed.
  var changes: [CookieChange] {
    keys.compactMap { key in
      guard let change = latest[key] else { return nil }
      switch (change.kind, found[key]) {
      case (.deleted, nil): return nil
      case (.changed, let found?) where found.isSame(as: change.cookie): return nil
      default: return change
      }
    }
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
    let replaced = try base.cookie(withKey: cookie.key)
    try base.insert(cookie)
    record(.changed, cookie, over: replaced)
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
      record(.deleted, cookie, over: cookie)
    }
    return cookies
  }

  /// Records a change of a cookie over the one stored with its key until then, if any.
  private func record(_ kind: CookieChange.Kind, _ cookie: Cookie, over stored: Cookie?) {
    if latest[cookie.key] == nil {
      keys.append(cookie.key)
      found[cookie.key] = stored
    }
    latest[cookie.key] = CookieChange(kind: kind, cookie: cookie)
  }
}

extension Cookie {
  /// Whether the two differ at most in when they were made and last used, which no one
  /// observes.
  fileprivate func isSame(as other: Cookie) -> Bool {
    var other = other
    other.creationTime = creationTime
    other.lastAccessTime = lastAccessTime
    return self == other
  }
}
