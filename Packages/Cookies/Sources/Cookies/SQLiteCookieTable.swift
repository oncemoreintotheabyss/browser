import Foundation

/// A cookie table in an SQLite database.
final class SQLiteCookieTable: CookieTable {
  private static let columns = """
    name, domain, is_host_only, path, value, expiry_time, creation_time, last_access_time,
    is_persistent, is_secure_only, is_http_only, same_site
    """
  private static let keyCondition = "name = ? AND domain = ? AND is_host_only = ? AND path = ?"

  let connection: SQLiteConnection

  init(connection: SQLiteConnection) {
    self.connection = connection
  }

  func cookie(withKey key: CookieKey) throws -> Cookie? {
    let sql = "SELECT \(Self.columns) FROM cookies WHERE \(Self.keyCondition)"
    return try connection.query(sql, Self.values(of: key)).first.map(Self.cookie)
  }

  func cookies(named name: String) throws -> [Cookie] {
    let sql = "SELECT \(Self.columns) FROM cookies WHERE name = ?"
    return try connection.query(sql, [.text(name)]).map(Self.cookie)
  }

  func cookies(inDomains domains: [String]) throws -> [Cookie] {
    guard !domains.isEmpty else { return [] }

    let placeholders = Array(repeating: "?", count: domains.count).joined(separator: ", ")
    let sql = "SELECT \(Self.columns) FROM cookies WHERE domain IN (\(placeholders))"
    return try connection.query(sql, domains.map { .text($0) }).map(Self.cookie)
  }

  func allCookies() throws -> [Cookie] {
    try connection.query("SELECT \(Self.columns) FROM cookies").map(Self.cookie)
  }

  func count() throws -> Int {
    Int(try connection.query("SELECT COUNT(*) FROM cookies").first?.integer(at: 0) ?? 0)
  }

  func latestCreationTime() throws -> Date? {
    guard let row = try connection.query("SELECT MAX(creation_time) FROM cookies").first else {
      return nil
    }

    return row.real(at: 0).map(Date.init(timeIntervalSince1970:))
  }

  func insert(_ cookie: Cookie) throws {
    let placeholders = Array(repeating: "?", count: 12).joined(separator: ", ")
    let sql = "INSERT OR REPLACE INTO cookies (\(Self.columns)) VALUES (\(placeholders))"
    try connection.execute(sql, Self.values(of: cookie))
  }

  func remove(_ keys: [CookieKey]) throws {
    for key in keys {
      try connection.execute("DELETE FROM cookies WHERE \(Self.keyCondition)", Self.values(of: key))
    }
  }

  func updateLastAccessTime(of keys: [CookieKey], to time: Date) throws {
    let sql = "UPDATE cookies SET last_access_time = ? WHERE \(Self.keyCondition)"
    for key in keys {
      try connection.execute(sql, [SQLiteValue(time)] + Self.values(of: key))
    }
  }

  @discardableResult
  func removeExpired(at now: Date) throws -> [Cookie] {
    try remove(where: "expiry_time < ?", [SQLiteValue(now)])
  }

  @discardableResult
  func removeSessionCookies() throws -> [Cookie] {
    try remove(where: "is_persistent = 0")
  }

  @discardableResult
  func removeAll() throws -> [Cookie] {
    try remove(where: "1")
  }

  /// Deletes the rows `condition` picks, and returns them as cookies.
  private func remove(where condition: String, _ values: [SQLiteValue] = []) throws -> [Cookie] {
    let sql = "DELETE FROM cookies WHERE \(condition) RETURNING \(Self.columns)"
    return try connection.query(sql, values).map(Self.cookie)
  }

  func transaction<Result>(_ body: () throws -> Result) throws -> Result {
    try connection.transaction(body)
  }

  private static func values(of key: CookieKey) -> [SQLiteValue] {
    [.text(key.name), .text(key.domain), SQLiteValue(key.isHostOnly), .text(key.path)]
  }

  private static func values(of cookie: Cookie) -> [SQLiteValue] {
    values(of: cookie.key) + [
      .text(cookie.value),
      SQLiteValue(cookie.expiryTime),
      SQLiteValue(cookie.creationTime),
      SQLiteValue(cookie.lastAccessTime),
      SQLiteValue(cookie.isPersistent),
      SQLiteValue(cookie.isSecureOnly),
      SQLiteValue(cookie.isHTTPOnly),
      .text(cookie.sameSite.rawValue),
    ]
  }

  private static func cookie(_ row: SQLiteRow) -> Cookie {
    Cookie(
      name: row.text(at: 0),
      value: row.text(at: 4),
      expiryTime: row.date(at: 5),
      domain: row.text(at: 1),
      path: row.text(at: 3),
      creationTime: row.date(at: 6),
      lastAccessTime: row.date(at: 7),
      isPersistent: row.flag(at: 8),
      isHostOnly: row.flag(at: 2),
      isSecureOnly: row.flag(at: 9),
      isHTTPOnly: row.flag(at: 10),
      sameSite: SameSite(rawValue: row.text(at: 11)) ?? .default
    )
  }
}
