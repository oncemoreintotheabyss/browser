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
    actions = PageActions(window: window, model: model)
  }

  @Test(arguments: [PageAction.flag, .readerMode])
  func `flag and reader mode follow the page, not the window`(action: PageAction) async {
    let other = model.openWindow()
    let otherActions = PageActions(window: other, model: model)

    await actions.toggle(action)

    #expect(actions.isOn(action))
    #expect(otherActions.isOn(action))

    window.show(swift)

    #expect(!actions.isOn(action))
    #expect(otherActions.isOn(action))

    await otherActions.toggle(action)

    #expect(!otherActions.isOn(action))
  }

  @Test
  func `a flag is still there at the next launch`() async {
    await actions.toggle(.flag)

    let nextLaunch = BrowserModel(
      engines: [FakeEngine()], store: model.store, homeURLOverride: model.homeURL)
    await nextLaunch.load()
    let nextActions = PageActions(window: nextLaunch.openWindow(), model: nextLaunch)

    #expect(nextActions.isOn(.flag))
    #expect(!nextActions.isOn(.readerMode))
  }

  @Test
  func `a flag is for the page at any place in it, and reader mode for one address`() async throws {
    let install = try #require(URL(string: "https://www.swift.org/#install"))
    window.show(install)
    await actions.toggle(.flag)
    await actions.toggle(.readerMode)

    window.show(swift)

    #expect(actions.isOn(.flag))
    #expect(!actions.isOn(.readerMode))
  }

  @Test
  func `a flag saved for a place in a page becomes one for the page`() async throws {
    let install = try #require(URL(string: "https://www.swift.org/#install"))
    try await model.store.setPageAction("flag", isOn: true, forPageAt: install)
    try await model.store.setPageAction("readerMode", isOn: true, forPageAt: install)
    await model.load()
    window.show(swift)

    #expect(actions.isOn(.flag))
    #expect(try await model.store.pageActions() == [swift: ["flag"], install: ["readerMode"]])

    await actions.toggle(.flag)

    #expect(try await model.store.pageActions() == [install: ["readerMode"]])
  }

  @Test
  func `a flag needs a page`() async {
    window.openTab()

    #expect(!actions.isAvailable(.flag))

    await actions.toggle(.flag)

    #expect(!actions.isOn(.flag))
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

  @Test
  func `liking a page keeps it, in every window, and leaves its bookmark alone`() async {
    let otherActions = PageActions(window: model.openWindow(), model: model)
    await actions.toggle(.bookmark)

    await actions.toggle(.favorite)

    #expect(otherActions.isOn(.favorite))
    #expect(model.likes.pages.map(\.url) == [URL(string: "https://example.com/")!])

    await otherActions.toggle(.favorite)

    #expect(!actions.isOn(.favorite))
    #expect(model.likes.pages.isEmpty)
    #expect(actions.isOn(.bookmark))
  }

  @Test
  func `a page to read later stays when it is opened, until it is taken out`() async {
    await actions.toggle(.readLater)

    window.show(swift)
    #expect(!actions.isOn(.readLater))

    window.show(URL(string: "https://example.com/")!)
    #expect(actions.isOn(.readLater))
    #expect(!actions.isOn(.favorite))

    await actions.toggle(.readLater)

    #expect(!actions.isOn(.readLater))
    #expect(model.readLater.pages.isEmpty)
  }

  @Test(arguments: [PageAction.favorite, .readLater])
  func `a kept page is still there at the next launch`(action: PageAction) async {
    await actions.toggle(action)

    let nextLaunch = BrowserModel(
      engines: [FakeEngine()], store: model.store, homeURLOverride: model.homeURL)
    await nextLaunch.load()

    #expect(PageActions(window: nextLaunch.openWindow(), model: nextLaunch).isOn(action))
  }

  @Test(arguments: [PageAction.favorite, .readLater])
  func `keeping a page needs a page`(action: PageAction) async {
    window.openTab()

    #expect(!actions.isAvailable(action))

    await actions.toggle(action)

    #expect(model.likes.pages.isEmpty)
    #expect(model.readLater.pages.isEmpty)
  }
}
