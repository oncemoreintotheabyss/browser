import BrowserData
import EngineInterface
import Foundation
import Testing

@testable import BrowserUI

/// Zooming a tab's page, remembered per site.
@MainActor
struct TabZoomTests {
  let page = FakePage()
  let store = InMemoryBrowserDataStore()
  let swift = URL(string: "https://www.swift.org/")!
  let swiftBlog = URL(string: "https://www.swift.org/blog/")!
  let example = URL(string: "https://example.com/")!

  private func makeTab() -> BrowserTabViewModel {
    BrowserTabViewModel(
      engine: FakeEngine(), page: page, searchProvider: .example, history: store,
      zoomStore: store)
  }

  @Test
  func `zoom steps up and down through the levels and back to actual size`() {
    #expect(ZoomSteps.larger(than: 1) == 1.1)
    #expect(ZoomSteps.smaller(than: 1) == 0.9)
    #expect(ZoomSteps.larger(than: 1.05) == 1.1)
    #expect(ZoomSteps.larger(than: 3) == 3)
    #expect(ZoomSteps.smaller(than: 0.5) == 0.5)
  }

  @Test
  func `zooming in sets the page's zoom and remembers it for the site`() async {
    let tab = makeTab()
    tab.load(swift)

    tab.zoomIn()
    tab.zoomIn()

    #expect(page.zoom == 1.25)
    #expect(await eventually { try await store.zoom(forPageAt: swiftBlog) == 1.25 })
  }

  @Test
  func `a page of a site with a remembered zoom gets it, and other sites their own size`()
    async throws
  {
    try await store.saveZoom(1.5, forPageAt: swift)
    let tab = makeTab()

    tab.load(swiftBlog)
    #expect(await eventually { page.zoom == 1.5 })
    tab.load(example)

    #expect(await eventually { page.zoom == 1 })
  }

  @Test
  func `actual size forgets the site's zoom`() async throws {
    try await store.saveZoom(2, forPageAt: swift)
    let tab = makeTab()
    tab.load(swift)
    #expect(await eventually { page.zoom == 2 })

    tab.resetZoom()

    #expect(page.zoom == 1)
    #expect(await eventually { try await store.zoom(forPageAt: swift) == nil })
  }
}
