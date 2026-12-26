import EngineInterface
import Foundation
import Testing

@testable import BrowserUI

/// Reader mode shows a page's article over it.
@MainActor
struct TabReaderTests {
  let reader: ReaderTab
  var tab: BrowserTabViewModel { reader.tab }
  var page: FakePage { reader.page }

  init() throws {
    reader = try ReaderTab()
  }

  @Test
  func `turning Reader mode on shows the article at the page's address, and off the page`()
    async throws
  {
    let article = try await reader.showArticle()

    #expect(article.loadedHTML?.contains("The river rose in the night") == true)
    #expect(article.currentURL == reader.home)
    #expect(tab.shownPage === article)

    await reader.actions.toggle(.readerMode)

    #expect(await eventually { tab.reader.article == nil })
    #expect(tab.shownPage === page)
    #expect(page.reloadCount == 0)
  }

  @Test
  func `the address, title, and history stay the page's own`() async throws {
    let article = try await reader.showArticle()
    article.finishLoading(title: "The article")

    #expect(tab.title == "Home")
    #expect(tab.pageURL == reader.home)
    #expect(!tab.isLoading)
    #expect(!tab.canGoBack)
  }

  @Test
  func `turned on while the page loads, it waits for the load to finish`() async throws {
    page.reload()
    await reader.actions.toggle(.readerMode)
    #expect(!(await reader.showsArticleSoon()))

    page.finishLoading(title: "Home")

    #expect(await eventually { reader.article != nil })
  }

  @Test
  func `a link followed in the article loads in the tab, whose own state decides`() async throws {
    let article = try await reader.showArticle()

    article.linkFollowed?(reader.swift)

    #expect(page.currentURL == reader.swift)
    #expect(await eventually { tab.reader.article == nil })
    page.finishLoading(title: "Swift")
    #expect(!(await reader.showsArticleSoon()))

    tab.goBack()
    page.finishLoading(title: "Home")

    #expect(await eventually { reader.article != nil })
  }

  @Test
  func `reloading makes the article again, and keeps the old one until then`() async throws {
    let article = try await reader.showArticle()

    tab.reload()
    #expect(await eventually { tab.isLoading })
    #expect(tab.shownPage === article)
    // Long enough for the tab to see that the page is loading.
    try await Task.sleep(for: .milliseconds(50))
    page.finishLoading(title: "Home")

    #expect(await eventually { tab.shownPage !== article && tab.reader.article != nil })
  }

  @Test
  func `a load that is stopped leaves the article where it was`() async throws {
    let article = try await reader.showArticle()

    page.showsURLWhenFinished = true
    tab.load(reader.swift)
    try await Task.sleep(for: .milliseconds(50))
    tab.stopLoading()
    try await Task.sleep(for: .milliseconds(100))

    #expect(tab.shownPage === article)
  }

  @Test
  func `a page that fails to load is not tried, and keeps Reader mode on`() async throws {
    page.reload()
    await reader.actions.toggle(.readerMode)
    page.failLoading(
      with: NavigationFailure(
        reason: .cannotFindHost, url: reader.home, description: "No such host"))

    #expect(!(await reader.showsArticleSoon()))
    #expect(!tab.reader.isNoticeShown)
    #expect(reader.isOn(at: reader.home))
  }

  @Test
  func `switching engines shows the article in the new one`() async throws {
    let article = try await reader.showArticle()

    tab.switchEngine(to: FakeEngine(identifier: "test.BrowserUI.OtherEngine"))
    #expect(await eventually { tab.reader.article == nil })
    let newPage = try #require(tab.page as? FakePage)
    newPage.html = page.html
    newPage.finishLoading(title: "Home")

    #expect(await eventually { reader.article != nil })
    #expect(tab.shownPage !== article)
  }

  @Test
  func `a change of font shows in the article`() async throws {
    let article = try await reader.showArticle()

    var settings = reader.model.settings
    settings.reader.font = .sansSerif
    reader.model.updateSettings(settings)

    #expect(await eventually { reader.article !== article && reader.article != nil })
    #expect(reader.article?.loadedHTML?.contains("sans-serif") == true)
  }
}
