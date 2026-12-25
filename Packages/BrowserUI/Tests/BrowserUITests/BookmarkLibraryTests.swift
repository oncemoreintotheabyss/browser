import BrowserData
import Foundation
import Testing

@testable import BrowserUI

@MainActor
struct BookmarkLibraryTests {
  let store = InMemoryBrowserDataStore()
  let library: BookmarkLibrary
  let swift = URL(string: "https://www.swift.org/")!

  init() {
    library = BookmarkLibrary(store: store)
  }

  @Test
  func `a bookmark added once is in the tree once`() async {
    await library.addBookmark(url: swift, title: "Swift")
    await library.addBookmark(url: swift, title: "Swift again")

    #expect(library.tree.map(\.item.title) == ["Swift"])
    #expect(library.contains(swift))
  }

  @Test
  func `a page with no title is bookmarked by its host`() async {
    await library.addBookmark(url: swift, title: "")

    #expect(library.tree.map(\.item.title) == ["www.swift.org"])
  }

  @Test
  func `removing a page's bookmark removes it from every folder, and nothing else`() async throws {
    let other = URL(string: "https://example.com/")!
    await library.addFolder(title: "Folder", in: nil)
    let folder = try #require(library.tree.first?.item)
    try await store.addBookmark(url: swift, title: "Swift")
    try await store.addBookmark(url: swift, title: "Swift, filed", in: folder.id, at: nil)
    try await store.addBookmark(url: other, title: "Example")
    await library.refresh()

    await library.removeBookmarks(of: swift)

    #expect(!library.contains(swift))
    #expect(library.tree.map(\.item.title) == ["Folder", "Example"])
  }

  @Test
  func `bookmarks in folders are found, renamed, moved, and deleted`() async throws {
    await library.addFolder(title: "Folder", in: nil)
    let folder = try #require(library.tree.first?.item)
    await library.addBookmark(url: swift, title: "Swift")
    let bookmark = try #require(library.tree.last?.item)

    await library.move(id: bookmark.id, to: folder.id, at: nil)
    await library.rename(id: bookmark.id, to: "Swift.org")

    #expect(library.contains(swift))
    #expect(library.tree.first?.children.map(\.item.title) == ["Swift.org"])

    #expect(library.folders == [folder])
    #expect(library.bookmarks(matching: "SWIFT.ORG").map(\.id) == [bookmark.id])
    #expect(library.bookmarks(matching: "folder").isEmpty)

    await library.delete(id: folder.id)
    #expect(library.tree.isEmpty)
    #expect(!library.contains(swift))
  }
}
