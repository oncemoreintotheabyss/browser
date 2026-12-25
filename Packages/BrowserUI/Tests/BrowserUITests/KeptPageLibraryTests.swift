import BrowserData
import Foundation
import Testing

@testable import BrowserUI

/// The likes, as their window shows them.
@MainActor
struct KeptPageLibraryTests {
  let store = InMemoryBrowserDataStore()
  let library: KeptPageLibrary
  let swift = URL(string: "https://www.swift.org/")!
  let example = URL(string: "https://example.com/")!

  init() {
    library = KeptPageLibrary(type: .like, store: store)
  }

  @Test
  func `pages are listed newest first, each once`() async {
    await library.add(url: swift, title: "Swift")
    await library.add(url: example, title: "")
    await library.add(url: swift, title: "Swift again")

    #expect(library.pages.map(\.title) == ["example.com", "Swift"])
    #expect(library.contains(swift))
  }

  @Test
  func `only pages of the library's type are in it`() async throws {
    try await store.addBookmark(url: swift, title: "Swift")
    try await store.addBookmark(url: swift, title: "Swift", type: .readLater, addedAt: .now)

    await library.refresh()

    #expect(library.pages.isEmpty)
  }

  @Test
  func `pages are found by title and address, and all are when nothing is typed`() async {
    await library.add(url: swift, title: "The language")
    await library.add(url: example, title: "Example")

    #expect(library.pages(matching: " ").map(\.url) == [example, swift])
    #expect(library.pages(matching: "SWIFT.org").map(\.url) == [swift])
    #expect(library.pages(matching: "exam").map(\.url) == [example])
    #expect(library.pages(matching: "nothing").isEmpty)
  }

  @Test
  func `a page is renamed, and removed by its address or its identifier`() async throws {
    await library.add(url: swift, title: "Swift")
    await library.add(url: example, title: "Example")
    let page = try #require(library.pages.first)

    await library.rename(id: page.id, to: "An example")
    #expect(library.pages.map(\.title) == ["An example", "Swift"])

    await library.delete(id: page.id)
    await library.remove(swift)
    #expect(library.pages.isEmpty)
  }
}
