public import Foundation

extension SQLiteBrowserDataStore: PageActionStore {
  public func pageActions() throws -> [URL: Set<String>] {
    let rows = try connection.query("SELECT url, action FROM page_actions")
    return rows.reduce(into: [:]) { actionsByPage, row in
      guard let url = row.url(at: 0) else { return }

      actionsByPage[url, default: []].insert(row.text(at: 1))
    }
  }

  public func setPageAction(_ action: String, isOn: Bool, forPageAt url: URL) throws {
    let sql =
      isOn
      ? "INSERT OR IGNORE INTO page_actions (url, action) VALUES (?, ?)"
      : "DELETE FROM page_actions WHERE url = ? AND action = ?"
    try connection.execute(sql, [SQLiteValue(url), .text(action)])
  }
}
