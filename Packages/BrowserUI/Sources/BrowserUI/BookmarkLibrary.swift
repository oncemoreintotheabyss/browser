import BrowserData
import Foundation
import Observation

/// The bookmarks as menus and lists show them: a copy of the store's tree,
/// read again after every change made through here.
///
/// A store that fails leaves the copy as it was.
@MainActor
@Observable
final class BookmarkLibrary {
  /// The top level of the bookmarks, each folder with its items.
  private(set) var tree: [BookmarkNode] = []

  private let store: any BookmarkStore

  init(store: any BookmarkStore) {
    self.store = store
  }

  /// Reads the tree from the store again.
  func refresh() async {
    guard let tree = try? await store.bookmarkTree() else { return }

    self.tree = tree
  }

  /// Whether any bookmark is of `url`.
  func contains(_ url: URL) -> Bool {
    Self.contains(url, in: tree)
  }

  private static func contains(_ url: URL, in nodes: [BookmarkNode]) -> Bool {
    nodes.contains { $0.item.url == url || contains(url, in: $0.children) }
  }

  /// Bookmarks `url` at the end of the top level, unless it is bookmarked
  /// already.
  func addBookmark(url: URL, title: String) async {
    guard !contains(url) else { return }

    let title = title.isEmpty ? (url.host() ?? url.absoluteString) : title
    _ = try? await store.addBookmark(url: url, title: title)
    await refresh()
  }

  func addFolder(title: String, in folderID: BookmarkItem.ID?) async {
    _ = try? await store.addBookmarkFolder(title: title, in: folderID, at: nil)
    await refresh()
  }

  func rename(id: BookmarkItem.ID, to title: String) async {
    try? await store.renameBookmarkItem(id: id, to: title)
    await refresh()
  }

  func move(id: BookmarkItem.ID, to folderID: BookmarkItem.ID?, at index: Int?) async {
    try? await store.moveBookmarkItem(id: id, to: folderID, at: index)
    await refresh()
  }

  func delete(id: BookmarkItem.ID) async {
    try? await store.deleteBookmarkItem(id: id)
    await refresh()
  }
}
