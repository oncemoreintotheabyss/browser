import Foundation

/// A cookie table held in memory, keyed by each cookie's identifying fields.
final class InMemoryCookieTable: CookieTable {
  private var cookiesByKey: [CookieKey: Cookie] = [:]
  private var latestCreation: Date?

  func cookie(withKey key: CookieKey) -> Cookie? {
    cookiesByKey[key]
  }

  func cookies(named name: String) -> [Cookie] {
    cookiesByKey.values.filter { $0.name == name }
  }

  func cookies(inDomains domains: [String]) -> [Cookie] {
    let domains = Set(domains)
    return cookiesByKey.values.filter { domains.contains($0.domain) }
  }

  func allCookies() -> [Cookie] {
    Array(cookiesByKey.values)
  }

  func count() -> Int {
    cookiesByKey.count
  }

  func latestCreationTime() -> Date? {
    latestCreation
  }

  func insert(_ cookie: Cookie) {
    cookiesByKey[cookie.key] = cookie
    latestCreation = max(latestCreation ?? cookie.creationTime, cookie.creationTime)
  }

  func remove(_ keys: [CookieKey]) {
    for key in keys {
      cookiesByKey[key] = nil
    }
  }

  func updateLastAccessTime(of keys: [CookieKey], to time: Date) {
    for key in keys {
      cookiesByKey[key]?.lastAccessTime = time
    }
  }

  @discardableResult
  func removeExpired(at now: Date) -> [Cookie] {
    remove { $0.isExpired(at: now) }
  }

  @discardableResult
  func removeSessionCookies() -> [Cookie] {
    remove { !$0.isPersistent }
  }

  @discardableResult
  func removeAll() -> [Cookie] {
    remove { _ in true }
  }

  /// Removes the cookies `isRemoved` picks, and returns them.
  private func remove(where isRemoved: (Cookie) -> Bool) -> [Cookie] {
    let removed = cookiesByKey.values.filter(isRemoved)
    for cookie in removed {
      cookiesByKey[cookie.key] = nil
    }
    return removed
  }

  /// Changes in memory cannot fail halfway, so `body` simply runs.
  func transaction<Result>(_ body: () throws -> Result) rethrows -> Result {
    try body()
  }
}
