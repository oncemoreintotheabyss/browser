import BrowserData
import Foundation
import Testing

@testable import BrowserUI

/// Opening a page from the bookmarks or history window shows it in the
/// browser window that was last in front.
@MainActor
struct FrontmostWindowTests {
  let swift = URL(string: "https://www.swift.org/")!

  private func makeLoadedModel() async -> BrowserModel {
    let model = BrowserModel(
      engines: [FakeEngine()],
      store: InMemoryBrowserDataStore(),
      homeURLOverride: URL(string: "https://example.com/")!
    )
    await model.load()
    return model
  }

  @Test
  func `a page opens in the window that was last in front`() async {
    let model = await makeLoadedModel()
    let first = model.openWindow()
    let second = model.openWindow()
    model.windowCameToFront(first)

    let shownIn = model.openInFrontmostWindow(swift)

    #expect(shownIn === first)
    #expect(first.selectedTab?.addressText == swift.absoluteString)
    #expect(second.selectedTab?.addressText == "https://example.com/")
  }

  @Test
  func `a page opens in a new tab, which is selected`() async {
    let model = await makeLoadedModel()
    let window = model.openWindow()

    model.openInFrontmostWindow(swift)

    #expect(window.tabs.map(\.addressText) == ["https://example.com/", swift.absoluteString])
    #expect(window.selectedTab?.addressText == swift.absoluteString)
  }

  @Test
  func `with none in front yet, a page opens in the newest window`() async {
    let model = await makeLoadedModel()
    _ = model.openWindow()
    let second = model.openWindow()

    model.openInFrontmostWindow(swift)

    #expect(second.selectedTab?.addressText == swift.absoluteString)
  }

  @Test
  func `when the window in front closes, a page opens in another`() async {
    let model = await makeLoadedModel()
    let first = model.openWindow()
    let second = model.openWindow()
    model.windowCameToFront(second)
    model.closeWindow(second)

    model.openInFrontmostWindow(swift)

    #expect(first.selectedTab?.addressText == swift.absoluteString)
  }

  @Test
  func `with no window open, the page waits for the next window to open`() async {
    let model = await makeLoadedModel()

    let shownIn = model.openInFrontmostWindow(swift)
    let window = model.openWindow()
    let nextWindow = model.openWindow()

    #expect(shownIn == nil)
    #expect(window.tabs.map(\.addressText) == [swift.absoluteString])
    #expect(nextWindow.tabs.map(\.addressText) == ["https://example.com/"])
  }

  @Test
  func `each window has an identity of its own, to bring it forward by`() async {
    let model = await makeLoadedModel()
    let first = model.openWindow()
    let second = model.openWindow()

    #expect(first.id != second.id)
  }
}
