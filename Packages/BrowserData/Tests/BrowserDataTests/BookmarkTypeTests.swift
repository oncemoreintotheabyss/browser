import BrowserData
import Foundation
import Testing

/// Likes and pages to read later, which are bookmarks of another type.
struct BookmarkTypeTests {
  @Test(arguments: StoreKind.allCases)
  func `the bookmarks of one type are read newest first`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      try await store.addBookmark(
        url: Examples.swift, title: "Swift", type: .like, addedAt: Examples.time(1))
      try await store.addBookmark(
        url: Examples.github, title: "GitHub", type: .like, addedAt: Examples.time(3))
      try await store.addBookmark(
        url: Examples.example, title: "Example", type: .like, addedAt: Examples.time(2))
      try await store.addBookmark(
        url: Examples.wikipedia, title: "Wikipedia", type: .readLater, addedAt: Examples.time(4))

      let likes = try await store.bookmarks(of: .like)
      let readLater = try await store.bookmarks(of: .readLater)

      #expect(likes.map(\.title) == ["GitHub", "Example", "Swift"])
      #expect(likes.map(\.type) == [.like, .like, .like])
      #expect(likes.first?.addedAt == Examples.time(3))
      #expect(readLater.map(\.url) == [Examples.wikipedia])
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `a page has one of each type, found and deleted on its own`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let bookmark = try await store.addBookmark(url: Examples.swift, title: "Swift")
      let like = try await store.addBookmark(
        url: Examples.swift, title: "Swift", type: .like, addedAt: Examples.time(0))
      let again = try await store.addBookmark(
        url: Examples.swift, title: "Swift again", type: .like, addedAt: Examples.time(1))
      #expect(again == like)

      #expect(try await store.bookmarks(for: Examples.swift, type: .like) == [like])
      #expect(try await store.bookmarks(for: Examples.swift, type: .readLater).isEmpty)

      try await store.deleteBookmarkItem(id: like.id)

      #expect(try await store.bookmarks(for: Examples.swift, type: .like).isEmpty)
      #expect(try await store.bookmarks(for: Examples.swift, type: .bookmark) == [bookmark])
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `likes are not among the bookmarks and their folders`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      try await store.addBookmark(
        url: Examples.swift, title: "Liked", type: .like, addedAt: Examples.time(0))
      let folder = try await store.addBookmarkFolder(title: "Folder", in: nil, at: nil)
      try await store.addBookmark(url: Examples.swift, title: "Bookmarked", in: nil, at: 1)

      #expect(try await store.bookmarkTree().map(\.item.title) == ["Folder", "Bookmarked"])
      #expect(try await store.bookmarkItems(in: nil).map(\.title) == ["Folder", "Bookmarked"])
      #expect(
        try await store.bookmarks(matching: "swift", limit: 10).map(\.title) == ["Bookmarked"])
      #expect(try await store.bookmarks(of: .bookmark).map(\.title) == ["Bookmarked"])
      #expect(folder.type == .bookmark)
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `a like does not go in a folder`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let folder = try await store.addBookmarkFolder(title: "Folder", in: nil, at: nil)
      let like = try await store.addBookmark(
        url: Examples.swift, title: "Swift", type: .like, addedAt: Examples.time(0))

      await #expect(throws: BrowserDataError.notKeptInFolders(like.id)) {
        try await store.moveBookmarkItem(id: like.id, to: folder.id, at: nil)
      }
      #expect(try await store.bookmarks(of: .like) == [like])
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `renaming and moving a bookmark keep the date it was added`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let folder = try await store.addBookmarkFolder(title: "Folder", in: nil, at: nil)
      let bookmark = try await store.addBookmark(
        url: Examples.swift, title: "Swift", type: .bookmark, addedAt: Examples.time(0))

      try await store.renameBookmarkItem(id: bookmark.id, to: "Swift.org")
      try await store.moveBookmarkItem(id: bookmark.id, to: folder.id, at: nil)

      let moved = try await store.bookmarkItems(in: folder.id)
      #expect(moved.map(\.title) == ["Swift.org"])
      #expect(moved.map(\.addedAt) == [Examples.time(0)])
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `clearing history keeps the icons of liked sites`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let icon = Data([0x89, 0x50, 0x4E, 0x47])
      try await store.recordVisit(url: Examples.swift, title: "Swift", at: Examples.time(0))
      try await store.addBookmark(
        url: Examples.swift, title: "Swift", type: .like, addedAt: Examples.time(0))
      try await store.saveIcon(icon, forPageAt: Examples.swift)

      try await store.deleteAllVisits()

      #expect(try await store.icon(forPageAt: Examples.swift) == icon)
    }
  }
}
