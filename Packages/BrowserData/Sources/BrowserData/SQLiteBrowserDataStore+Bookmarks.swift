public import Foundation

extension SQLiteBrowserDataStore: BookmarkStore {
  private static let itemColumns = "id, folder_id, url, title, type, added_at"

  public func bookmarkTree() throws -> [BookmarkNode] {
    let items = try connection.query(
      "SELECT \(Self.itemColumns) FROM bookmark_items WHERE type = ? ORDER BY position",
      [Self.value(.bookmark)]
    )
    return BookmarkNode.tree(of: items.compactMap(bookmarkItem(from:)))
  }

  public func bookmarkItems(in folderID: BookmarkItem.ID?) throws -> [BookmarkItem] {
    try connection.query(
      """
      SELECT \(Self.itemColumns) FROM bookmark_items
      WHERE folder_id IS ? AND type = ? ORDER BY position
      """,
      [Self.value(folderID), Self.value(.bookmark)]
    )
    .compactMap(bookmarkItem(from:))
  }

  public func bookmarks(of type: BookmarkType) throws -> [BookmarkItem] {
    try connection.query(
      """
      SELECT \(Self.itemColumns) FROM bookmark_items
      WHERE url IS NOT NULL AND type = ? ORDER BY added_at DESC, id
      """,
      [Self.value(type)]
    )
    .compactMap(bookmarkItem(from:))
  }

  public func bookmarks(for url: URL, type: BookmarkType) throws -> [BookmarkItem] {
    try connection.query(
      """
      SELECT \(Self.itemColumns) FROM bookmark_items
      WHERE url = ? AND type = ? ORDER BY added_at DESC, id
      """,
      [SQLiteValue(url), Self.value(type)]
    )
    .compactMap(bookmarkItem(from:))
  }

  public func bookmarks(matching text: String, limit: Int) throws -> [BookmarkItem] {
    let matchText = MatchText(text: text)
    guard !matchText.isEmpty else { return [] }

    let pattern = SQLiteValue.text(SQLiteTextMatch.likePattern(containing: matchText.lowercased))
    return try connection.query(
      #"""
      SELECT \#(Self.itemColumns) FROM bookmark_items
      WHERE url IS NOT NULL AND type = ?
        AND (title LIKE ? ESCAPE '\' OR url LIKE ? ESCAPE '\')
      ORDER BY lower(title), id LIMIT ?
      """#,
      [Self.value(.bookmark), pattern, pattern, SQLiteValue(limit)]
    )
    .compactMap(bookmarkItem(from:))
  }

  @discardableResult
  public func addBookmark(url: URL, title: String, in folderID: BookmarkItem.ID?, at index: Int?)
    throws -> BookmarkItem
  {
    let item = BookmarkItem(
      id: UUID(), kind: .bookmark(url), title: title, folderID: folderID, addedAt: .now)
    return try add(item, at: index)
  }

  @discardableResult
  public func addBookmark(url: URL, title: String, type: BookmarkType, addedAt: Date)
    throws -> BookmarkItem
  {
    let item = BookmarkItem(
      id: UUID(), kind: .bookmark(url), type: type, title: title, folderID: nil, addedAt: addedAt)
    if type == .bookmark { return try add(item, at: nil) }
    if let existing = try bookmarks(for: url, type: type).first { return existing }

    try insertRow(of: item)
    return try existingBookmarkItem(id: item.id)
  }

  @discardableResult
  public func addBookmarkFolder(title: String, in folderID: BookmarkItem.ID?, at index: Int?)
    throws -> BookmarkItem
  {
    let item = BookmarkItem(
      id: UUID(), kind: .folder, title: title, folderID: folderID, addedAt: .now)
    return try add(item, at: index)
  }

  public func moveBookmarkItem(id: BookmarkItem.ID, to folderID: BookmarkItem.ID?, at index: Int?)
    throws
  {
    try connection.transaction {
      let item = try existingBookmarkItem(id: id)
      guard item.type == .bookmark else { throw BrowserDataError.notKeptInFolders(id) }

      try checkFolder(folderID)
      if item.isFolder, try isFolder(folderID, inside: id) {
        throw BrowserDataError.folderMovedIntoItself(id)
      }

      var oldOrder = try orderedIDs(in: item.folderID)
      oldOrder.removeAll { $0 == id }
      try connection.execute(
        "UPDATE bookmark_items SET folder_id = ? WHERE id = ?",
        [Self.value(folderID), Self.value(id)]
      )
      try renumber(oldOrder)
      try insert(id, into: folderID, at: index)
    }
  }

  public func renameBookmarkItem(id: BookmarkItem.ID, to title: String) throws {
    _ = try existingBookmarkItem(id: id)
    try connection.execute(
      "UPDATE bookmark_items SET title = ? WHERE id = ?",
      [.text(title), Self.value(id)]
    )
  }

  public func deleteBookmarkItem(id: BookmarkItem.ID) throws {
    _ = try existingBookmarkItem(id: id)
    try connection.execute("DELETE FROM bookmark_items WHERE id = ?", [Self.value(id)])
  }

  private static func value(_ id: BookmarkItem.ID?) -> SQLiteValue {
    id.map { .text($0.uuidString) } ?? .null
  }

  private static func value(_ type: BookmarkType) -> SQLiteValue {
    .text(type.rawValue)
  }

  /// Adds an item to the tree, and returns it as read back, so that its date
  /// is as exact as the database keeps it.
  private func add(_ item: BookmarkItem, at index: Int?) throws -> BookmarkItem {
    try connection.transaction {
      try checkFolder(item.folderID)
      try insertRow(of: item)
      try insert(item.id, into: item.folderID, at: index)
      return try existingBookmarkItem(id: item.id)
    }
  }

  private func insertRow(of item: BookmarkItem) throws {
    try connection.execute(
      """
      INSERT INTO bookmark_items (id, folder_id, url, title, type, added_at, position)
      VALUES (?, ?, ?, ?, ?, ?, 0)
      """,
      [
        Self.value(item.id), Self.value(item.folderID), item.url.map(SQLiteValue.init) ?? .null,
        .text(item.title), Self.value(item.type), item.addedAt.map(SQLiteValue.init) ?? .null,
      ]
    )
  }

  /// Puts an item, already in the folder, at `index` among its other items.
  private func insert(_ id: BookmarkItem.ID, into folderID: BookmarkItem.ID?, at index: Int?) throws
  {
    var order = try orderedIDs(in: folderID)
    order.removeAll { $0 == id }
    order.insert(id, at: min(index ?? order.endIndex, order.endIndex))
    try renumber(order)
  }

  private func orderedIDs(in folderID: BookmarkItem.ID?) throws -> [BookmarkItem.ID] {
    try connection.query(
      "SELECT id FROM bookmark_items WHERE folder_id IS ? AND type = ? ORDER BY position",
      [Self.value(folderID), Self.value(.bookmark)]
    )
    .compactMap { UUID(uuidString: $0.text(at: 0)) }
  }

  private func renumber(_ order: [BookmarkItem.ID]) throws {
    for (position, id) in order.enumerated() {
      try connection.execute(
        "UPDATE bookmark_items SET position = ? WHERE id = ?",
        [SQLiteValue(position), Self.value(id)]
      )
    }
  }

  private func existingBookmarkItem(id: BookmarkItem.ID) throws -> BookmarkItem {
    let rows = try connection.query(
      "SELECT \(Self.itemColumns) FROM bookmark_items WHERE id = ?",
      [Self.value(id)]
    )
    guard let item = rows.first.flatMap(bookmarkItem(from:)) else {
      throw BrowserDataError.bookmarkItemNotFound(id)
    }

    return item
  }

  /// Throws unless `folderID` is the top level or an existing folder.
  private func checkFolder(_ folderID: BookmarkItem.ID?) throws {
    guard let folderID else { return }
    guard try existingBookmarkItem(id: folderID).isFolder else {
      throw BrowserDataError.notAFolder(folderID)
    }
  }

  /// Whether `folderID` is `ancestorID` or a folder somewhere inside it.
  private func isFolder(_ folderID: BookmarkItem.ID?, inside ancestorID: BookmarkItem.ID) throws
    -> Bool
  {
    var current = folderID
    while let id = current {
      if id == ancestorID { return true }
      current = try existingBookmarkItem(id: id).folderID
    }
    return false
  }

  private func bookmarkItem(from row: SQLiteRow) -> BookmarkItem? {
    guard let id = UUID(uuidString: row.text(at: 0)),
      let type = BookmarkType(rawValue: row.text(at: 4))
    else { return nil }

    let folderID = row.optionalText(at: 1).flatMap(UUID.init(uuidString:))
    let kind = row.url(at: 2).map(BookmarkItem.Kind.bookmark) ?? .folder
    let addedAt = row.values[5] == .null ? nil : row.date(at: 5)
    return BookmarkItem(
      id: id, kind: kind, type: type, title: row.text(at: 3), folderID: folderID, addedAt: addedAt)
  }
}
