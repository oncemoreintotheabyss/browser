import Foundation
import Testing

@testable import BrowserUI

/// While an article shows, zooming changes one size for every article.
@MainActor
struct ReaderZoomTests {
  let reader: ReaderTab
  var tab: BrowserTabViewModel { reader.tab }

  init() throws {
    reader = try ReaderTab()
  }

  @Test
  func `zooming an article is remembered, and leaves the site's zoom alone`() async throws {
    let article = try await reader.showArticle()

    tab.zoomIn()
    tab.zoomIn()

    #expect(article.zoom == 1.25)
    #expect(tab.zoom == 1.25)
    #expect(reader.page.zoom == 1)
    #expect(await eventually { try await reader.model.store.loadSettings().reader.zoom == 1.25 })
    #expect(try await reader.model.store.zoom(forPageAt: reader.home) == nil)

    tab.zoomOut()
    #expect(article.zoom == 1.1)

    tab.resetZoom()
    #expect(article.zoom == 1)
    #expect(reader.model.settings.reader.zoom == 1)
  }

  @Test
  func `the next article has the size of the last, and the page its own`() async throws {
    _ = try await reader.showArticle()
    tab.zoomIn()
    await reader.actions.toggle(.readerMode)
    #expect(await eventually { tab.reader.article == nil })

    #expect(tab.zoom == 1)
    tab.zoomOut()
    #expect(reader.page.zoom == 0.9)
    #expect(reader.model.settings.reader.zoom == 1.1)

    #expect(try await reader.showArticle().zoom == 1.1)
  }

  @Test
  func `articles in other tabs and windows change with it`() async throws {
    let article = try await reader.showArticle()
    let otherTab = try #require(reader.model.openWindow().selectedTab)
    let otherPage = try #require(otherTab.page as? FakePage)
    otherPage.html = reader.page.html
    otherPage.finishLoading(title: "Home")
    #expect(await eventually { otherTab.reader.article != nil })

    otherTab.zoomIn()

    #expect(article.zoom == 1.1)
    #expect(otherTab.reader.article?.zoom == 1.1)
    #expect(otherPage.zoom == 1)
  }
}
