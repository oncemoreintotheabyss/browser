public import Foundation

extension SQLiteBrowserDataStore: ZoomStore {
  public func saveZoom(_ zoom: Double, forPageAt url: URL) throws {
    guard let key = SiteKey.key(for: url) else { return }
    guard zoom != 1 else {
      return try connection.execute("DELETE FROM zoom_levels WHERE host = ?", [.text(key)])
    }

    try connection.execute(
      "INSERT OR REPLACE INTO zoom_levels (host, zoom) VALUES (?, ?)", [.text(key), .real(zoom)])
  }

  public func zoom(forPageAt url: URL) throws -> Double? {
    guard let key = SiteKey.key(for: url) else { return nil }

    let rows = try connection.query("SELECT zoom FROM zoom_levels WHERE host = ?", [.text(key)])
    return rows.first?.real(at: 0)
  }
}
