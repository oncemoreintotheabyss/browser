import Foundation
import Testing

@testable import BrowserUI

/// Reader mode on a page that has no article says so and turns itself off.
@MainActor
struct NoArticleTests {
  let reader: ReaderTab
  var tab: BrowserTabViewModel { reader.tab }

  init() throws {
    reader = try ReaderTab()
    reader.page.html = try PageFixture.noArticle.html
  }

  @Test
  func `it says so for a while, and the page stays`() async {
    tab.reader.noticeDuration = .milliseconds(200)

    await reader.actions.toggle(.readerMode)

    #expect(await eventually { tab.reader.isNoticeShown })
    #expect(tab.reader.article == nil)
    #expect(await eventually { !tab.reader.isNoticeShown })
  }

  @Test
  func `it turns itself off for the page, in the store too`() async {
    await reader.actions.toggle(.readerMode)

    #expect(await eventually { !reader.isOn(at: reader.home) })
    #expect(tab.reader.isNoticeShown)
    #expect(
      await eventually {
        try await reader.model.store.pageActions()[reader.home]?.contains("readerMode") != true
      })
  }

  @Test
  func `a page that is not HTML has none`() async {
    reader.page.html = nil

    await reader.actions.toggle(.readerMode)

    #expect(await eventually { tab.reader.isNoticeShown })
  }

  @Test
  func `a page that has lost its article when it is loaded again shows itself`() async throws {
    reader.page.html = try PageFixture.article.html
    _ = try await reader.showArticle()

    reader.page.html = try PageFixture.noArticle.html
    tab.reload()
    try await Task.sleep(for: .milliseconds(50))
    reader.page.finishLoading(title: "Home")

    #expect(await eventually { tab.reader.isNoticeShown })
    #expect(tab.reader.article == nil)
    #expect(await eventually { !reader.isOn(at: reader.home) })
  }

  @Test
  func `the notice goes when the tab goes elsewhere`() async {
    await reader.actions.toggle(.readerMode)
    #expect(await eventually { tab.reader.isNoticeShown })

    reader.window.show(reader.swift)

    #expect(await eventually { !tab.reader.isNoticeShown })
  }
}
