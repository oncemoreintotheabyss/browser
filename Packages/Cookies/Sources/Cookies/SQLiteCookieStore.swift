public import Foundation

/// A cookie store kept in an SQLite database file, through the system's
/// SQLite library, so cookies outlive the process.
///
/// An actor, so it can be used from any thread; its calls run one at a time
/// on the one connection it owns, each in a transaction. Session cookies are
/// stored too: call `endSession()` when the user agent decides the session
/// is over (at launch, unless it restores the last session).
public actor SQLiteCookieStore: CookieStore {
  private let jar: CookieJar
  private let table: SQLiteCookieTable

  /// Opens the database at `url`, creating it and any missing folders, and
  /// brings its tables up to date.
  ///
  /// - Throws: ``SQLiteError`` when the file cannot be opened, or when it was
  ///   written by a newer version of this package.
  public init(
    url: URL,
    clock: any CookieClock = SystemCookieClock(),
    publicSuffixList: PublicSuffixList = .bundled,
    limits: CookieStoreLimits = CookieStoreLimits()
  ) throws {
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(),
      withIntermediateDirectories: true
    )
    let connection = try SQLiteConnection(url: url)
    try connection.executeScript("PRAGMA journal_mode = WAL;")
    try Self.migrate(connection)
    table = SQLiteCookieTable(connection: connection)
    jar = CookieJar(clock: clock, publicSuffixList: publicSuffixList, limits: limits)
  }

  /// The number of migrations the database has had.
  var schemaVersion: Int {
    get throws {
      Int(try table.connection.query("PRAGMA user_version").first?.integer(at: 0) ?? 0)
    }
  }

  @discardableResult
  public func receive(setCookie: String, for request: CookieRequest) throws -> Cookie? {
    try jar.receive(setCookie: setCookie, for: request, in: table)
  }

  public func cookieString(for request: CookieRequest) throws -> String {
    try jar.cookieString(for: request, in: table)
  }

  public func cookieList(for request: CookieRequest) throws -> [Cookie] {
    try jar.cookieList(for: request, in: table)
  }

  public func set(_ cookie: CookieInit, for request: CookieRequest) throws -> Bool {
    try jar.set(cookie, for: request, in: table)
  }

  public func cookies() throws -> [Cookie] {
    try jar.cookies(in: table)
  }

  public func endSession() throws {
    try table.removeSessionCookies()
  }

  public func removeAll() throws {
    try table.removeAll()
  }

  private static func migrate(_ connection: SQLiteConnection) throws {
    let version = Int(try connection.query("PRAGMA user_version").first?.integer(at: 0) ?? 0)
    let latest = SQLiteCookieSchema.migrations.count
    guard version <= latest else {
      throw SQLiteError(
        code: 0,
        message: "the database is at schema version \(version); this version knows \(latest)"
      )
    }
    guard version < latest else { return }

    try connection.transaction {
      for migration in SQLiteCookieSchema.migrations[version...] {
        try connection.executeScript(migration)
      }
      try connection.executeScript("PRAGMA user_version = \(latest)")
    }
  }
}
