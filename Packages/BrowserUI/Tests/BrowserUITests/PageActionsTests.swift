import BrowserData
import Foundation
import Testing

@testable import BrowserUI

/// The page actions, as the actions drawer and the Page menu use them.
@MainActor
struct PageActionsTests {
  let swift = URL(string: "https://www.swift.org/")!
  let model = BrowserModel(
    engines: [FakeEngine()],
    store: InMemoryBrowserDataStore(),
    homeURLOverride: URL(string: "https://example.com/")!
  )
  let window: BrowserWindowViewModel
  let actions: PageActions

  init() {
    window = model.openWindow()
    actions = PageActions(window: window, bookmarks: model.bookmarks)
  }

  @Test
  func `the bookmark action bookmarks the page, and again removes the bookmark`() async {
    #expect(!actions.isOn(.bookmark))

    await actions.toggle(.bookmark)

    #expect(actions.isOn(.bookmark))
    #expect(model.bookmarks.tree.map(\.item.url) == [URL(string: "https://example.com/")!])

    await actions.toggle(.bookmark)

    #expect(!actions.isOn(.bookmark))
    #expect(model.bookmarks.tree.isEmpty)
  }

  @Test
  func `the bookmark action is on only for the page that is bookmarked`() async {
    await actions.toggle(.bookmark)

    window.show(swift)

    #expect(!actions.isOn(.bookmark))
  }

  @Test
  func `deleting the bookmark elsewhere turns the bookmark action off`() async throws {
    await actions.toggle(.bookmark)
    let bookmark = try #require(model.bookmarks.tree.first?.item)

    await model.bookmarks.delete(id: bookmark.id)

    #expect(!actions.isOn(.bookmark))
  }

  @Test
  func `the bookmark action needs a page`() async {
    window.openTab()

    #expect(!actions.isAvailable(.bookmark))

    await actions.toggle(.bookmark)

    #expect(model.bookmarks.tree.isEmpty)

    window.show(swift)

    #expect(actions.isAvailable(.bookmark))
  }
}
