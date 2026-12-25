import BrowserData
import Foundation
import Observation

/// The pages kept as one type of bookmark that has no folders, such as the
/// likes, as menus and lists show them: a copy of the store's, read again
/// after every change made through here. ``BookmarkLibrary`` has the plain
/// bookmarks and their folders.
///
/// A store that fails leaves the copy as it was.
@MainActor
@Observable
final class KeptPageLibrary {
  let type: BookmarkType

  /// The pages, newest first.
  private(set) var pages: [BookmarkItem] = []

  private let store: any BookmarkStore

  init(type: BookmarkType, store: any BookmarkStore) {
    self.type = type
    self.store = store
  }

  /// Reads the pages from the store again.
  func refresh() async {
    guard let pages = try? await store.bookmarks(of: type) else { return }

    self.pages = pages
  }

  func contains(_ url: URL) -> Bool {
    pages.contains { $0.url == url }
  }

  /// The pages whose title or address contains `text`, ignoring case, or
  /// all of them when it is blank.
  func pages(matching text: String) -> [BookmarkItem] {
    let text = text.trimmingCharacters(in: .whitespaces)
    guard !text.isEmpty else { return pages }

    return pages.filter { $0.isPage(matching: text) }
  }

  /// Keeps the page at `url`, unless it is kept already.
  func add(url: URL, title: String) async {
    let title = BookmarkItem.title(for: url, titled: title)
    _ = try? await store.addBookmark(url: url, title: title, type: type, addedAt: .now)
    await refresh()
  }

  /// Takes the page at `url` out.
  func remove(_ url: URL) async {
    for page in pages where page.url == url {
      try? await store.deleteBookmarkItem(id: page.id)
    }
    await refresh()
  }

  func rename(id: BookmarkItem.ID, to title: String) async {
    try? await store.renameBookmarkItem(id: id, to: title)
    await refresh()
  }

  func delete(id: BookmarkItem.ID) async {
    try? await store.deleteBookmarkItem(id: id)
    await refresh()
  }
}
