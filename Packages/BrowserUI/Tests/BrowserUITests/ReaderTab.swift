import BrowserData
import EngineInterface
import Foundation
import Testing

@testable import BrowserUI

/// A window whose tab has just loaded a page with an article.
@MainActor
struct ReaderTab {
  let home = URL(string: "https://example.com/")!
  let swift = URL(string: "https://www.swift.org/")!
  let model = BrowserModel(
    engines: [FakeEngine()],
    store: InMemoryBrowserDataStore(),
    homeURLOverride: URL(string: "https://example.com/")!
  )
  let window: BrowserWindowViewModel
  let actions: PageActions
  let tab: BrowserTabViewModel
  let page: FakePage

  init() throws {
    window = model.openWindow()
    actions = PageActions(window: window, model: model)
    tab = try #require(window.selectedTab)
    page = try #require(tab.page as? FakePage)
    page.html = try PageFixture.article.html
    page.finishLoading(title: "Home")
  }

  /// The page showing the article, if one does.
  var article: FakePage? {
    tab.reader.article as? FakePage
  }

  /// Whether Reader mode is on for `url`.
  func isOn(at url: URL) -> Bool {
    model.pageActions.isOn(.readerMode, forPageAt: url)
  }

  /// Turns Reader mode on and waits for the article.
  func showArticle() async throws -> FakePage {
    await actions.toggle(.readerMode)
    try #require(await eventually { article != nil })
    return try #require(article)
  }

  /// Whether an article shows up in a while too short to wait in vain.
  func showsArticleSoon() async -> Bool {
    await eventually(timeout: .milliseconds(200)) { article != nil }
  }
}
