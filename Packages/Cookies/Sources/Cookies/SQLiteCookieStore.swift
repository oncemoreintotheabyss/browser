public import Foundation
import Synchronization

/// A cookie store kept in an SQLite database file, through the system's
/// SQLite library, so cookies outlive the process.
///
/// An actor, so it can be used from any thread; its calls run one at a time
/// on the one connection it owns, each in a transaction. Session cookies are
/// stored too: call `endSession()` when the user agent decides the session
/// is over (at launch, unless it restores the last session).
public actor SQLiteCookieStore: SynchronousCookieStore, ObservableCookieStore {
  private let jar: CookieJar

  /// The table, behind a lock as well as the actor, so that a call that cannot wait for the
  /// actor is atomic against every other call too.
  private let table: Mutex<SQLiteCookieTable>

  private let observers = CookieChangeObservers()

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
    table = Mutex(SQLiteCookieTable(connection: connection))
    jar = CookieJar(clock: clock, publicSuffixList: publicSuffixList, limits: limits)
  }

  /// The number of migrations the database has had.
  var schemaVersion: Int {
    get throws {
      try table.withLock {
        Int(try $0.connection.query("PRAGMA user_version").first?.integer(at: 0) ?? 0)
      }
    }
  }

  public nonisolated func changes() -> AsyncStream<[CookieChange]> {
    observers.stream()
  }

  public nonisolated func observeChanges(
    _ observer: @escaping @Sendable ([CookieChange]) -> Void
  ) -> CookieChangeObservation {
    observers.observe(observer)
  }

  @discardableResult
  public func receive(setCookie: String, for request: CookieRequest) throws -> Cookie? {
    try changing { try jar.receive(setCookie: setCookie, for: request, in: $0) }
  }

  public func cookieString(for request: CookieRequest) throws -> String {
    try changing { try jar.cookieString(for: request, in: $0) }
  }

  @discardableResult
  public nonisolated func receiveSynchronously(setCookie: String, for request: CookieRequest)
    throws -> Cookie?
  {
    try changing { try jar.receive(setCookie: setCookie, for: request, in: $0) }
  }

  public nonisolated func cookieStringSynchronously(for request: CookieRequest) throws -> String {
    try changing { try jar.cookieString(for: request, in: $0) }
  }

  public func cookieList(for request: CookieRequest) throws -> [Cookie] {
    try changing { try jar.cookieList(for: request, in: $0) }
  }

  public func set(_ cookie: CookieInit, for request: CookieRequest) throws -> Bool {
    try changing { try jar.set(cookie, for: request, in: $0) }
  }

  public func cookies() throws -> [Cookie] {
    try changing { try jar.cookies(in: $0) }
  }

  public func endSession() throws {
    _ = try changing { try $0.removeSessionCookies() }
  }

  public func removeAll() throws {
    _ = try changing { try $0.removeAll() }
  }

  /// Runs `body` on the table, holding its lock, and tells the observers the changes it made.
  private nonisolated func changing<Result: Sendable>(
    _ body: (RecordingCookieTable<SQLiteCookieTable>) throws -> Result
  ) throws -> Result {
    try table.withLock { table in
      let recording = RecordingCookieTable(table)
      let result = try body(recording)
      observers.publish(recording.changes)
      return result
    }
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
