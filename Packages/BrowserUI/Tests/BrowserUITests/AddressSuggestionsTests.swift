import BrowserData
import Foundation
import Testing

@testable import BrowserUI

@MainActor
struct AddressSuggestionsTests {
  let store = InMemoryBrowserDataStore()
  let suggestions: AddressSuggestions
  let swift = URL(string: "https://www.swift.org/")!
  let forums = URL(string: "https://forums.swift.org/")!
  let github = URL(string: "https://github.com/swiftlang/swift")!
  let time = Date(timeIntervalSince1970: 1_800_000_000)

  init() {
    suggestions = AddressSuggestions(store: store)
  }

  @Test
  func `bookmarks come before history, and a page is suggested once`() async {
    await store.recordVisit(url: swift, title: "Swift", at: time)
    await store.recordVisit(url: github, title: "swiftlang/swift", at: time)
    _ = try? await store.addBookmark(url: forums, title: "Swift Forums")
    _ = try? await store.addBookmark(url: swift, title: "Swift")

    await suggestions.update(for: "swift")

    #expect(suggestions.items.map(\.url) == [swift, forums, github])
    #expect(suggestions.items.map(\.source) == [.bookmark, .bookmark, .history])
  }

  @Test
  func `the arrow keys move the highlight within the list`() async {
    await store.recordVisit(url: swift, title: "Swift", at: time)
    await store.recordVisit(url: forums, title: "Swift Forums", at: time)
    await suggestions.update(for: "swift")
    #expect(suggestions.highlighted == nil)

    suggestions.moveHighlightDown()
    suggestions.moveHighlightDown()
    suggestions.moveHighlightDown()
    #expect(suggestions.highlightedIndex == 1)

    suggestions.moveHighlightUp()
    suggestions.moveHighlightUp()
    #expect(suggestions.highlighted == nil)
  }

  @Test
  func `new text clears the highlight and clearing empties the list`() async {
    await store.recordVisit(url: swift, title: "Swift", at: time)
    await suggestions.update(for: "swift")
    suggestions.moveHighlightDown()

    await suggestions.update(for: "swift.org")
    #expect(suggestions.highlighted == nil)

    suggestions.clear()
    #expect(suggestions.items.isEmpty)
  }
}
