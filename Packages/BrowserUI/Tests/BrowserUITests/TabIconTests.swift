import BrowserData
import EngineInterface
import Foundation
import Testing

@testable import BrowserUI

/// A tab hands the icon its page fetched to the shared site icons.
@MainActor
struct TabIconTests {
  let page = FakePage()
  let store = InMemoryBrowserDataStore()
  let swift = URL(string: "https://www.swift.org/")!

  private func icon() throws -> PageIcon {
    PageIcon(
      url: URL(string: "https://www.swift.org/favicon.ico")!, data: try SiteIconFixture.data())
  }

  @Test
  func `the page's icon is shown for its site and saved with its history`() async throws {
    let icons = SiteIcons(store: store)
    let tab = BrowserTabViewModel(
      engine: FakeEngine(), page: page, searchProvider: .example, history: store, siteIcons: icons)

    tab.load(swift)
    page.icon = try icon()

    #expect(await eventually { icons.image(forPageAt: swift) != nil })
    #expect(await eventually { try await store.icon(forPageAt: swift) != nil })
  }

  @Test
  func `a tab that records no history shows the icon without saving it`() async throws {
    let icons = SiteIcons(store: store)
    let tab = BrowserTabViewModel(
      engine: FakeEngine(), page: page, searchProvider: .example, siteIcons: icons)

    tab.load(swift)
    page.icon = try icon()

    #expect(await eventually { icons.image(forPageAt: swift) != nil })
    let stored = try await store.icon(forPageAt: swift)
    #expect(stored == nil)
  }
}
