public import Foundation

extension InMemoryBrowserDataStore: BookmarkStore {
  public func bookmarkTree() -> [BookmarkNode] {
    BookmarkNode.tree(of: allBookmarkItems(in: nil))
  }

  public func bookmarkItems(in folderID: BookmarkItem.ID?) -> [BookmarkItem] {
    (bookmarkOrder[folderID] ?? []).compactMap { bookmarkItemsByID[$0] }
  }

  public func bookmarks(of type: BookmarkType) -> [BookmarkItem] {
    let ofType = bookmarkItemsByID.values.filter { !$0.isFolder && $0.type == type }
    return ofType.sorted {
      let (first, second) = ($0.addedAt ?? .distantPast, $1.addedAt ?? .distantPast)
      return first == second ? $0.id.uuidString < $1.id.uuidString : first > second
    }
  }

  public func bookmarks(for url: URL, type: BookmarkType) -> [BookmarkItem] {
    bookmarks(of: type).filter { $0.url == url }
  }

  public func bookmarks(matching text: String, limit: Int) -> [BookmarkItem] {
    let matchText = MatchText(text: text)
    guard !matchText.isEmpty else { return [] }

    let matching = bookmarkItemsByID.values.filter { item in
      guard let url = item.url, item.type == .bookmark else { return false }
      return matchText.isFound(in: item.title) || matchText.isFound(in: url.absoluteString)
    }
    let byTitle = matching.sorted {
      ($0.title.lowercased(), $0.id.uuidString) < ($1.title.lowercased(), $1.id.uuidString)
    }
    return Array(byTitle.prefix(limit))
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
    if let existing = bookmarks(for: url, type: type).first { return existing }

    bookmarkItemsByID[item.id] = item
    return item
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
    let item = try existingBookmarkItem(id: id)
    guard item.type == .bookmark else { throw BrowserDataError.notKeptInFolders(id) }

    try checkFolder(folderID)
    if item.isFolder, try isFolder(folderID, inside: id) {
      throw BrowserDataError.folderMovedIntoItself(id)
    }

    bookmarkOrder[item.folderID]?.removeAll { $0 == id }
    bookmarkItemsByID[id]?.folderID = folderID
    insert(id, into: folderID, at: index)
  }

  public func renameBookmarkItem(id: BookmarkItem.ID, to title: String) throws {
    _ = try existingBookmarkItem(id: id)
    bookmarkItemsByID[id]?.title = title
  }

  public func deleteBookmarkItem(id: BookmarkItem.ID) throws {
    let item = try existingBookmarkItem(id: id)
    bookmarkOrder[item.folderID]?.removeAll { $0 == id }
    for descendant in [item] + allBookmarkItems(in: id) {
      bookmarkItemsByID[descendant.id] = nil
      bookmarkOrder[descendant.id] = nil
    }
  }

  private func add(_ item: BookmarkItem, at index: Int?) throws -> BookmarkItem {
    try checkFolder(item.folderID)
    bookmarkItemsByID[item.id] = item
    insert(item.id, into: item.folderID, at: index)

    return item
  }

  private func insert(_ id: BookmarkItem.ID, into folderID: BookmarkItem.ID?, at index: Int?) {
    var order = bookmarkOrder[folderID] ?? []
    order.insert(id, at: min(index ?? order.endIndex, order.endIndex))
    bookmarkOrder[folderID] = order
  }

  /// Every item in a folder and in the folders inside it, each folder's
  /// items in order.
  private func allBookmarkItems(in folderID: BookmarkItem.ID?) -> [BookmarkItem] {
    bookmarkItems(in: folderID).flatMap { item in
      [item] + (item.isFolder ? allBookmarkItems(in: item.id) : [])
    }
  }

  private func existingBookmarkItem(id: BookmarkItem.ID) throws -> BookmarkItem {
    guard let item = bookmarkItemsByID[id] else { throw BrowserDataError.bookmarkItemNotFound(id) }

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
}
