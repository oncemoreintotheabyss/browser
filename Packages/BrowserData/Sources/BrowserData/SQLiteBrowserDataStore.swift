public import Foundation

/// A store that keeps everything in one SQLite database file, using the
/// system's SQLite library.
///
/// An actor, so it can be used from any thread; its calls run one at a time
/// on the one connection it owns.
public actor SQLiteBrowserDataStore: BrowserDataStore {
  let connection: SQLiteConnection

  /// Opens the database at `url`, creating it and any missing folders, and
  /// brings its tables up to date.
  ///
  /// - Throws: ``SQLiteError`` when the file cannot be opened, or when it was
  ///   written by a newer version of this package.
  public init(url: URL) throws {
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(),
      withIntermediateDirectories: true
    )
    connection = try SQLiteConnection(url: url)
    try connection.executeScript("PRAGMA journal_mode = WAL; PRAGMA foreign_keys = ON;")
    try Self.migrate(connection)
  }

  /// The number of migrations the database has had.
  var schemaVersion: Int {
    get throws {
      Int(try connection.query("PRAGMA user_version").first?.integer(at: 0) ?? 0)
    }
  }

  private static func migrate(_ connection: SQLiteConnection) throws {
    let version = Int(try connection.query("PRAGMA user_version").first?.integer(at: 0) ?? 0)
    let latest = SQLiteSchema.migrations.count
    guard version <= latest else {
      throw SQLiteError(
        code: 0,
        message: "the database is at schema version \(version); this version knows \(latest)"
      )
    }
    guard version < latest else { return }

    try connection.transaction {
      for migration in SQLiteSchema.migrations[version...] {
        try connection.executeScript(migration)
      }
      try connection.executeScript("PRAGMA user_version = \(latest)")
    }
  }
}
