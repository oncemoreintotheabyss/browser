public import Foundation
import WebURL

/// An HSTS store kept in an SQLite database file, through the system's SQLite library, so
/// Known HSTS Hosts outlive the process.
///
/// An actor, so it can be used from any thread; its calls run one at a time on the one
/// connection it owns, each in a transaction.
public actor SQLiteHSTSStore: HSTSStore {
  private let policy: HSTSPolicy
  private let table: SQLiteHSTSTable

  /// Opens the database at `url`, creating it and any missing folders, and brings its table up
  /// to date. Throws when the file cannot be opened, or when a newer version of this package
  /// wrote it.
  public init(
    url: URL,
    clock: any HSTSClock = SystemHSTSClock(),
    preloadList: any HSTSPreloadList = EmptyHSTSPreloadList()
  ) throws {
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(),
      withIntermediateDirectories: true
    )
    let connection = try SQLiteConnection(url: url)
    try connection.executeScript("PRAGMA journal_mode = WAL;")
    try Self.migrate(connection)
    table = SQLiteHSTSTable(connection: connection)
    policy = HSTSPolicy(clock: clock, preloadList: preloadList)
  }

  @discardableResult
  public func receive(_ fieldValues: [String], for url: WebURL, overSecureTransport: Bool) throws
    -> HSTSEntry?
  {
    try table.connection.transaction {
      try policy.receive(fieldValues, for: url, overSecureTransport: overSecureTransport, in: table)
    }
  }

  public func isKnownHSTSHost(_ host: WebURL.Host?) throws -> Bool {
    try table.connection.transaction { try policy.isKnownHSTSHost(host, in: table) }
  }

  public func isPreloaded(_ host: WebURL.Host?) -> Bool {
    policy.isPreloaded(host)
  }

  public func upgraded(_ url: WebURL) throws -> WebURL {
    try table.connection.transaction { try policy.upgraded(url, in: table) }
  }

  public func entries() throws -> [HSTSEntry] {
    try table.connection.transaction { try policy.entries(in: table) }
  }

  public func remove(host: String) throws {
    try table.remove(host: host)
  }

  public func removeAll() throws {
    try table.removeAll()
  }

  /// The number of migrations the database has had.
  var schemaVersion: Int {
    get throws {
      Int(try table.connection.query("PRAGMA user_version").first?.integer(at: 0) ?? 0)
    }
  }

  private static func migrate(_ connection: SQLiteConnection) throws {
    let version = Int(try connection.query("PRAGMA user_version").first?.integer(at: 0) ?? 0)
    let latest = SQLiteHSTSTable.migrations.count
    guard version <= latest else {
      throw SQLiteError(
        code: 0,
        message: "the database is at schema version \(version); this version knows \(latest)"
      )
    }
    guard version < latest else { return }

    try connection.transaction {
      for migration in SQLiteHSTSTable.migrations[version...] {
        try connection.executeScript(migration)
      }
      try connection.executeScript("PRAGMA user_version = \(latest)")
    }
  }
}
