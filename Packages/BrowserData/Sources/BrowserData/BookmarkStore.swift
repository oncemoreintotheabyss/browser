public import Foundation

/// Where bookmarks are kept: a tree of folders and bookmarks, each folder's
/// items in an order the person chooses.
///
/// A `folderID` of `nil` means the top level. An `index` says where among a
/// folder's items an item goes; `nil` or an index past the end puts it last.
public protocol BookmarkStore: Sendable {
  /// Every bookmark and folder, as a tree.
  func bookmarkTree() async throws -> [BookmarkNode]

  /// The items directly in a folder, in order.
  func bookmarkItems(in folderID: BookmarkItem.ID?) async throws -> [BookmarkItem]

  /// Every bookmark of `url`, wherever it is.
  func bookmarks(for url: URL) async throws -> [BookmarkItem]

  /// Bookmarks (not folders) whose title or URL contains `text`, ignoring
  /// case, ordered by title.
  func bookmarks(matching text: String, limit: Int) async throws -> [BookmarkItem]

  @discardableResult
  func addBookmark(url: URL, title: String, in folderID: BookmarkItem.ID?, at index: Int?)
    async throws -> BookmarkItem

  @discardableResult
  func addBookmarkFolder(title: String, in folderID: BookmarkItem.ID?, at index: Int?)
    async throws -> BookmarkItem

  /// Moves an item, and everything in it, to `index` in another folder or in
  /// the same one. The index counts the folder's items without the one being
  /// moved.
  func moveBookmarkItem(id: BookmarkItem.ID, to folderID: BookmarkItem.ID?, at index: Int?)
    async throws

  func renameBookmarkItem(id: BookmarkItem.ID, to title: String) async throws

  /// Deletes an item, and everything in it when it is a folder.
  func deleteBookmarkItem(id: BookmarkItem.ID) async throws
}

extension BookmarkStore {
  /// Adds a bookmark at the end of the top level.
  @discardableResult
  public func addBookmark(url: URL, title: String) async throws -> BookmarkItem {
    try await addBookmark(url: url, title: title, in: nil, at: nil)
  }
}
