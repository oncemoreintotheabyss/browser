public import Foundation

extension SQLiteBrowserDataStore: IconStore {
  public func saveIcon(_ data: Data, forPageAt url: URL) throws {
    guard let key = IconKey.key(for: url) else { return }

    try connection.execute(
      "INSERT OR REPLACE INTO icons (host, data, saved_at) VALUES (?, ?, ?)",
      [.text(key), .blob(data), SQLiteValue(Date.now)]
    )
  }

  public func icon(forPageAt url: URL) throws -> Data? {
    guard let key = IconKey.key(for: url) else { return nil }

    let rows = try connection.query("SELECT data FROM icons WHERE host = ?", [.text(key)])
    return try rows.first?.blob(at: 0)
  }
}
