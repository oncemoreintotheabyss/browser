public import Foundation

extension InMemoryBrowserDataStore: BookmarkStore {
  public func bookmarkTree() -> [BookmarkNode] {
    BookmarkNode.tree(of: allBookmarkItems(in: nil))
  }

  public func bookmarkItems(in folderID: BookmarkItem.ID?) -> [BookmarkItem] {
    (bookmarkOrder[folderID] ?? []).compactMap { bookmarkItemsByID[$0] }
  }

  public func bookmarks(for url: URL) -> [BookmarkItem] {
    bookmarkItemsByID.values.filter { $0.url == url }
  }

  public func bookmarks(matching text: String, limit: Int) -> [BookmarkItem] {
    let matchText = MatchText(text: text)
    guard !matchText.isEmpty else { return [] }

    let matching = bookmarkItemsByID.values.filter { item in
      guard let url = item.url else { return false }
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
    try add(
      BookmarkItem(id: UUID(), kind: .bookmark(url), title: title, folderID: folderID), at: index)
  }

  @discardableResult
  public func addBookmarkFolder(title: String, in folderID: BookmarkItem.ID?, at index: Int?)
    throws -> BookmarkItem
  {
    try add(BookmarkItem(id: UUID(), kind: .folder, title: title, folderID: folderID), at: index)
  }

  public func moveBookmarkItem(id: BookmarkItem.ID, to folderID: BookmarkItem.ID?, at index: Int?)
    throws
  {
    let item = try existingBookmarkItem(id: id)
    try checkFolder(folderID)
    if item.isFolder, try isFolder(folderID, inside: id) {
      throw BrowserDataError.folderMovedIntoItself(id)
    }

    bookmarkOrder[item.folderID]?.removeAll { $0 == id }
    let moved = BookmarkItem(id: id, kind: item.kind, title: item.title, folderID: folderID)
    bookmarkItemsByID[id] = moved
    insert(id, into: folderID, at: index)
  }

  public func renameBookmarkItem(id: BookmarkItem.ID, to title: String) throws {
    let item = try existingBookmarkItem(id: id)
    bookmarkItemsByID[id] = BookmarkItem(
      id: id, kind: item.kind, title: title, folderID: item.folderID)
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
