import Foundation

/// The cookie store as the algorithms see it: synchronous reads and writes,
/// made by one actor at a time.
///
/// Each store (`InMemoryCookieStore`, `SQLiteCookieStore`) is an actor that
/// owns one table and runs the storage model and retrieval algorithms on it
/// without suspending, so every algorithm sees and changes the store
/// atomically.
protocol CookieTable: AnyObject {
  /// The cookie with `key`, if there is one.
  func cookie(withKey key: CookieKey) throws -> Cookie?

  /// Every cookie named `name`.
  func cookies(named name: String) throws -> [Cookie]

  /// Every cookie whose domain is one of `domains`.
  func cookies(inDomains domains: [String]) throws -> [Cookie]

  /// Every cookie.
  func allCookies() throws -> [Cookie]

  /// How many cookies there are.
  func count() throws -> Int

  /// The latest creation-time of any cookie the table has held, or nil.
  func latestCreationTime() throws -> Date?

  /// Adds `cookie`, replacing any cookie with the same key.
  func insert(_ cookie: Cookie) throws

  /// Removes the cookies with these keys.
  func remove(_ keys: [CookieKey]) throws

  /// Sets the last-access-time of the cookies with these keys.
  func updateLastAccessTime(of keys: [CookieKey], to time: Date) throws

  /// Removes every cookie whose expiry-time is before `now`, and returns them.
  @discardableResult
  func removeExpired(at now: Date) throws -> [Cookie]

  /// Removes every cookie that is not persistent, and returns them.
  @discardableResult
  func removeSessionCookies() throws -> [Cookie]

  /// Removes every cookie, and returns them.
  @discardableResult
  func removeAll() throws -> [Cookie]

  /// Runs `body` so that its changes are kept together or not at all.
  func transaction<Result>(_ body: () throws -> Result) throws -> Result
}
