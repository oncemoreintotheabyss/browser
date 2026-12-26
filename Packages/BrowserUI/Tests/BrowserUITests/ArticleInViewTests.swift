import Foundation
import Testing

@testable import BrowserUI

/// What works on the page in view works on the article while it shows.
@MainActor
struct ArticleInViewTests {
  let reader: ReaderTab
  var tab: BrowserTabViewModel { reader.tab }
  var page: FakePage { reader.page }

  init() throws {
    reader = try ReaderTab()
  }

  @Test
  func `find searches the article, and switching closes the find bar`() async throws {
    tab.showFindBar()
    let article = try await reader.showArticle()
    #expect(!tab.findBar.isShown)
    #expect(page.hasEndedFind)

    tab.showFindBar()
    await tab.find("river")
    #expect(article.searches.map(\.text) == ["river"])
    #expect(page.searches.isEmpty)

    await reader.actions.toggle(.readerMode)

    #expect(await eventually { !tab.findBar.isShown })
    #expect(article.hasEndedFind)
  }

  @Test
  func `the snapshot is of the article, once that has loaded`() async throws {
    let before = tab.snapshotSubject
    let article = try await reader.showArticle()
    #expect(tab.snapshotSubject == nil)

    article.finishLoading(title: "")
    #expect(tab.snapshotSubject != nil)
    #expect(tab.snapshotSubject != before)
    await tab.refreshSnapshot()

    #expect(article.snapshotCount == 1)
    #expect(page.snapshotCount == 0)
    #expect(tab.snapshotURL == reader.home)
  }

  @Test
  func `a download started in the article is listed`() async throws {
    let article = try await reader.showArticle()

    article.startDownload(reader.swift.appending(path: "swift.zip"))

    #expect(reader.model.downloads.downloads.count == 1)
  }

  @Test
  func `the article follows the page's zoom and place in the window`() async throws {
    let article = try await reader.showArticle()

    tab.zoomIn()
    tab.setTopInset(20)
    #expect(article.zoom == 1.1)
    #expect(page.zoom == 1.1)
    #expect(article.topInset == 20)

    await reader.actions.toggle(.readerMode)
    #expect(await eventually { tab.reader.article == nil })
    let nextArticle = try await reader.showArticle()

    #expect(nextArticle.zoom == 1.1)
    #expect(nextArticle.topInset == 20)
  }

  @Test
  func `the page is silent under its article, and the article under a flag's cover`() async throws {
    let article = try await reader.showArticle()
    #expect(await eventually { page.isMediaSuspended })
    #expect(!article.isMediaSuspended)

    await reader.actions.toggle(.flag)
    #expect(await eventually { article.isMediaSuspended })

    await reader.actions.toggle(.flag)
    await reader.actions.toggle(.readerMode)
    #expect(await eventually { !page.isMediaSuspended })
  }
}
