import Foundation

/// Known HSTS Hosts in an SQLite table, one row per host.
final class SQLiteHSTSTable: HSTSTable {
  /// The numbered migrations; the database's `user_version` is how many have run.
  static let migrations = [
    """
    CREATE TABLE hsts_hosts (
      host TEXT NOT NULL PRIMARY KEY,
      expiry REAL NOT NULL,
      include_subdomains INTEGER NOT NULL
    ) WITHOUT ROWID;
    CREATE INDEX hsts_hosts_by_expiry ON hsts_hosts (expiry);
    """
  ]

  let connection: SQLiteConnection

  init(connection: SQLiteConnection) {
    self.connection = connection
  }

  func entry(forHost host: String) throws -> HSTSEntry? {
    let rows = try connection.query(
      "SELECT host, expiry, include_subdomains FROM hsts_hosts WHERE host = ?",
      [.text(host)]
    )
    return rows.first.map(Self.entry)
  }

  func store(_ entry: HSTSEntry) throws {
    try connection.execute(
      "INSERT OR REPLACE INTO hsts_hosts (host, expiry, include_subdomains) VALUES (?, ?, ?)",
      [.text(entry.host), SQLiteValue(entry.expiry), SQLiteValue(entry.includeSubDomains)]
    )
  }

  func remove(host: String) throws {
    try connection.execute("DELETE FROM hsts_hosts WHERE host = ?", [.text(host)])
  }

  func entries() throws -> [HSTSEntry] {
    try connection.query("SELECT host, expiry, include_subdomains FROM hsts_hosts").map(Self.entry)
  }

  func removeAll() throws {
    try connection.execute("DELETE FROM hsts_hosts")
  }

  private static func entry(_ row: SQLiteRow) -> HSTSEntry {
    HSTSEntry(host: row.text(at: 0), expiry: row.date(at: 1), includeSubDomains: row.flag(at: 2))
  }
}
