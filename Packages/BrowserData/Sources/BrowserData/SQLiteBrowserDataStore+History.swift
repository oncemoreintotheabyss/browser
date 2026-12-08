public import Foundation

extension SQLiteBrowserDataStore: HistoryStore {
  private static let pageColumns = "p.url, p.title, p.visit_count, p.last_visited_at"
  private static let mostVisitedFirst = "p.visit_count DESC, p.last_visited_at DESC, p.url"

  @discardableResult
  public func recordVisit(url: URL, title: String, at date: Date) throws -> HistoryVisit {
    try connection.transaction {
      let page = try connection.query(
        """
        INSERT INTO pages (url, address_key, title, visit_count, last_visited_at)
          VALUES (?, ?, ?, 1, ?)
        ON CONFLICT (url) DO UPDATE SET
          visit_count = visit_count + 1,
          last_visited_at = max(last_visited_at, excluded.last_visited_at),
          title = CASE WHEN excluded.title = '' THEN title ELSE excluded.title END
        RETURNING id, title
        """,
        [SQLiteValue(url), .text(MatchText.addressKey(for: url)), .text(title), SQLiteValue(date)]
      )
      guard let page = page.first else {
        throw SQLiteError(code: 0, message: "recording a visit returned no page")
      }

      try connection.execute(
        "INSERT INTO visits (page_id, visited_at) VALUES (?, ?)",
        [.integer(page.integer(at: 0)), SQLiteValue(date)]
      )
      return HistoryVisit(
        id: connection.lastInsertedRowID,
        url: url,
        title: page.text(at: 1),
        visitedAt: date
      )
    }
  }

  public func updateTitle(_ title: String, for url: URL) throws {
    try connection.execute(
      "UPDATE pages SET title = ? WHERE url = ?", [.text(title), SQLiteValue(url)])
  }

  public func recentVisits(limit: Int) throws -> [HistoryVisit] {
    try historyVisits(where: "1", values: [], limit: limit)
  }

  public func visits(matching text: String, limit: Int) throws -> [HistoryVisit] {
    let matchText = MatchText(text: text)
    guard !matchText.isEmpty else { return [] }

    let match = SQLiteTextMatch(matchText)
    return try historyVisits(
      where: "v.page_id IN (SELECT p.id FROM \(match.source) WHERE \(match.condition))",
      values: match.values,
      limit: limit
    )
  }

  public func mostVisitedPages(limit: Int) throws -> [VisitedPage] {
    try connection.query(
      "SELECT \(Self.pageColumns) FROM pages p ORDER BY \(Self.mostVisitedFirst) LIMIT ?",
      [SQLiteValue(limit)]
    )
    .compactMap(visitedPage(from:))
  }

  public func suggestedPages(matching text: String, limit: Int) throws -> [VisitedPage] {
    let matchText = MatchText(text: text)
    guard !matchText.isEmpty else { return [] }

    let prefix = matchText.addressPrefix
    let prefixRange: [SQLiteValue] = [.text(prefix), .text(prefix + "\u{10FFFF}")]
    let startingWithText = try connection.query(
      """
      SELECT \(Self.pageColumns) FROM pages p
      WHERE p.address_key >= ? AND p.address_key < ?
      ORDER BY \(Self.mostVisitedFirst) LIMIT ?
      """,
      prefixRange + [SQLiteValue(limit)]
    )

    let match = SQLiteTextMatch(matchText)
    let containingText = try connection.query(
      """
      SELECT \(Self.pageColumns) FROM \(match.source)
      WHERE \(match.condition) AND NOT (p.address_key >= ? AND p.address_key < ?)
      ORDER BY \(Self.mostVisitedFirst) LIMIT ?
      """,
      match.values + prefixRange + [SQLiteValue(limit - startingWithText.count)]
    )

    return (startingWithText + containingText).compactMap(visitedPage(from:))
  }

  public func deleteVisit(id: HistoryVisit.ID) throws {
    try connection.transaction {
      let pages = try connection.query(
        "DELETE FROM visits WHERE id = ? RETURNING page_id", [.integer(id)])
      try recount(pageIDs: pages.map { $0.integer(at: 0) })
    }
  }

  public func deleteVisits(in range: Range<Date>) throws {
    try connection.transaction {
      let pages = try connection.query(
        "DELETE FROM visits WHERE visited_at >= ? AND visited_at < ? RETURNING page_id",
        [SQLiteValue(range.lowerBound), SQLiteValue(range.upperBound)]
      )
      try recount(pageIDs: Set(pages.map { $0.integer(at: 0) }))
      try deleteUnusedIcons()
    }
  }

  public func deleteAllVisits() throws {
    try connection.transaction {
      try connection.executeScript("DELETE FROM visits; DELETE FROM pages;")
      try deleteUnusedIcons()
    }
  }

  private func historyVisits(where condition: String, values: [SQLiteValue], limit: Int) throws
    -> [HistoryVisit]
  {
    try connection.query(
      """
      SELECT v.id, p.url, p.title, v.visited_at FROM visits v JOIN pages p ON p.id = v.page_id
      WHERE \(condition) ORDER BY v.visited_at DESC, v.id DESC LIMIT ?
      """,
      values + [SQLiteValue(limit)]
    )
    .compactMap { row in
      row.url(at: 1).map {
        HistoryVisit(
          id: row.integer(at: 0), url: $0, title: row.text(at: 2), visitedAt: row.date(at: 3))
      }
    }
  }

  private func visitedPage(from row: SQLiteRow) -> VisitedPage? {
    guard let url = row.url(at: 0) else { return nil }

    return VisitedPage(
      url: url,
      title: row.text(at: 1),
      visitCount: Int(row.integer(at: 2)),
      lastVisitedAt: row.date(at: 3)
    )
  }

  /// Brings each page's count and last visit up to date with its visits,
  /// and forgets the pages left with none.
  private func recount(pageIDs: some Sequence<Int64>) throws {
    for pageID in pageIDs {
      try connection.execute(
        """
        UPDATE pages SET
          visit_count = (SELECT count(*) FROM visits WHERE page_id = pages.id),
          last_visited_at = coalesce(
            (SELECT max(visited_at) FROM visits WHERE page_id = pages.id), last_visited_at)
        WHERE id = ?
        """,
        [.integer(pageID)]
      )
      try connection.execute(
        "DELETE FROM pages WHERE id = ? AND visit_count = 0", [.integer(pageID)])
    }
  }
}
