import BrowserData
import Foundation
import Testing

struct BookmarkStoreTests {
  @Test(arguments: StoreKind.allCases)
  func `bookmarks are added at the end unless given a place`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      try await store.addBookmark(url: Examples.swift, title: "Swift")
      try await store.addBookmark(url: Examples.github, title: "GitHub")
      try await store.addBookmark(url: Examples.example, title: "Example", in: nil, at: 0)

      let items = try await store.bookmarkItems(in: nil)

      #expect(items.map(\.title) == ["Example", "Swift", "GitHub"])
      #expect(items.map(\.url) == [Examples.example, Examples.swift, Examples.github])
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `folders hold bookmarks and other folders`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let work = try await store.addBookmarkFolder(title: "Work", in: nil, at: nil)
      let swift = try await store.addBookmarkFolder(title: "Swift", in: work.id, at: nil)
      try await store.addBookmark(url: Examples.swift, title: "Swift.org", in: swift.id, at: nil)
      try await store.addBookmark(url: Examples.github, title: "GitHub", in: work.id, at: nil)
      try await store.addBookmark(url: Examples.example, title: "Example")

      let tree = try await store.bookmarkTree()

      #expect(tree.map(\.item.title) == ["Work", "Example"])
      #expect(tree.first?.children.map(\.item.title) == ["Swift", "GitHub"])
      #expect(tree.first?.children.first?.children.map(\.item.url) == [Examples.swift])
      #expect(work.isFolder)
      #expect(try await store.bookmarkItems(in: swift.id).map(\.folderID) == [swift.id])
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `an item moves between folders and within one`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let folder = try await store.addBookmarkFolder(title: "Folder", in: nil, at: nil)
      let swift = try await store.addBookmark(url: Examples.swift, title: "Swift")
      let github = try await store.addBookmark(url: Examples.github, title: "GitHub")
      let example = try await store.addBookmark(url: Examples.example, title: "Example")

      try await store.moveBookmarkItem(id: example.id, to: nil, at: 1)
      #expect(
        try await store.bookmarkItems(in: nil).map(\.title) == [
          "Folder", "Example", "Swift", "GitHub",
        ])

      try await store.moveBookmarkItem(id: swift.id, to: folder.id, at: nil)
      try await store.moveBookmarkItem(id: github.id, to: folder.id, at: 0)

      #expect(try await store.bookmarkItems(in: nil).map(\.title) == ["Folder", "Example"])
      #expect(try await store.bookmarkItems(in: folder.id).map(\.title) == ["GitHub", "Swift"])
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `a folder cannot move into itself or its own folders`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let outer = try await store.addBookmarkFolder(title: "Outer", in: nil, at: nil)
      let inner = try await store.addBookmarkFolder(title: "Inner", in: outer.id, at: nil)

      await #expect(throws: BrowserDataError.folderMovedIntoItself(outer.id)) {
        try await store.moveBookmarkItem(id: outer.id, to: outer.id, at: nil)
      }
      await #expect(throws: BrowserDataError.folderMovedIntoItself(outer.id)) {
        try await store.moveBookmarkItem(id: outer.id, to: inner.id, at: nil)
      }
      #expect(try await store.bookmarkItems(in: nil).map(\.id) == [outer.id])
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `nothing goes into a bookmark or a missing folder`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let bookmark = try await store.addBookmark(url: Examples.swift, title: "Swift")
      let missing = UUID()

      await #expect(throws: BrowserDataError.notAFolder(bookmark.id)) {
        try await store.addBookmark(url: Examples.github, title: "GitHub", in: bookmark.id, at: nil)
      }
      await #expect(throws: BrowserDataError.bookmarkItemNotFound(missing)) {
        try await store.addBookmarkFolder(title: "Lost", in: missing, at: nil)
      }
      await #expect(throws: BrowserDataError.bookmarkItemNotFound(missing)) {
        try await store.renameBookmarkItem(id: missing, to: "Lost")
      }
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `renaming keeps an item where it is`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      try await store.addBookmark(url: Examples.example, title: "Example")
      let swift = try await store.addBookmark(url: Examples.swift, title: "Swift")

      try await store.renameBookmarkItem(id: swift.id, to: "The Swift Programming Language")

      let items = try await store.bookmarkItems(in: nil)
      #expect(items.map(\.title) == ["Example", "The Swift Programming Language"])
      #expect(items.last?.url == Examples.swift)
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `deleting a folder deletes what is in it`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let folder = try await store.addBookmarkFolder(title: "Folder", in: nil, at: nil)
      let inner = try await store.addBookmarkFolder(title: "Inner", in: folder.id, at: nil)
      try await store.addBookmark(url: Examples.swift, title: "Swift", in: inner.id, at: nil)
      try await store.addBookmark(url: Examples.example, title: "Example")

      try await store.deleteBookmarkItem(id: folder.id)

      #expect(try await store.bookmarkTree().map(\.item.title) == ["Example"])
      #expect(try await store.bookmarks(for: Examples.swift, type: .bookmark).isEmpty)
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `bookmarks are found by URL and by text`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let folder = try await store.addBookmarkFolder(title: "Swift things", in: nil, at: nil)
      let nested = try await store.addBookmark(
        url: Examples.swift, title: "Docs", in: folder.id, at: nil)
      let top = try await store.addBookmark(url: Examples.swift, title: "Swift")
      try await store.addBookmark(url: Examples.github, title: "Code")

      let forURL = try await store.bookmarks(for: Examples.swift, type: .bookmark)
      let matching = try await store.bookmarks(matching: "SWIFT", limit: 10)

      #expect(Set(forURL) == [nested, top])
      #expect(matching.map(\.title) == ["Code", "Docs", "Swift"])
      #expect(try await store.bookmarks(matching: "docs", limit: 10) == [nested])
    }
  }
}
