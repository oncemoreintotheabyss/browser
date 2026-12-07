import Foundation

extension SQLiteBrowserDataStore {
  /// Deletes the icons of sites that no page in history and no bookmark is
  /// on, so clearing history does not leave a list of the sites cleared.
  func deleteUnusedIcons() throws {
    let rows = try connection.query(
      "SELECT url FROM pages UNION SELECT url FROM bookmark_items WHERE url IS NOT NULL", [])
    let usedHosts = Set(rows.compactMap { URL(string: $0.text(at: 0)).flatMap(SiteKey.key) })
    let iconHosts = try connection.query("SELECT host FROM icons", []).map { $0.text(at: 0) }
    for host in iconHosts where !usedHosts.contains(host) {
      try connection.execute("DELETE FROM icons WHERE host = ?", [.text(host)])
    }
  }
}
