import EngineInterface
import Foundation
import Testing

@testable import BrowserUI

/// The find bar of a tab, driving its page's find in page.
@MainActor
struct TabFindTests {
  let page = FakePage()
  let tab: BrowserTabViewModel

  init() {
    page.matchCount = 3
    tab = BrowserTabViewModel(engine: FakeEngine(), page: page, searchProvider: .example)
  }

  @Test
  func `showing the find bar asks for its field`() {
    tab.showFindBar()

    #expect(tab.findBar.isShown)
    #expect(tab.findBar.isFocusRequested)
  }

  @Test
  func `typing searches, and next and previous step through the matches`() async {
    tab.showFindBar()

    await tab.find("swift")
    await tab.findNext()
    await tab.findNext()
    await tab.findPrevious()

    #expect(page.searches.map(\.text) == ["swift", "swift", "swift", "swift"])
    #expect(page.searches.map(\.direction) == [.forward, .forward, .forward, .backward])
    #expect(tab.findBar.result == FindResult(matchCount: 3, currentMatch: 1))
    #expect(tab.findBar.summary == "2 of 3")
  }

  @Test
  func `find next with the bar hidden shows it and searches the last text again`() async {
    tab.showFindBar()
    await tab.find("swift")
    tab.hideFindBar()

    await tab.findNext()

    #expect(tab.findBar.isShown)
    #expect(page.searches.last?.text == "swift")
  }

  @Test
  func `hiding the bar ends find on the page but keeps the text`() async {
    tab.showFindBar()
    await tab.find("swift")

    tab.hideFindBar()

    #expect(!tab.findBar.isShown)
    #expect(page.hasEndedFind)
    #expect(tab.findBar.text == "swift")
    #expect(tab.findBar.result == nil)
  }

  @Test
  func `the summary says when nothing is found, and nothing for empty text`() async {
    page.matchCount = 0
    tab.showFindBar()

    await tab.find("swift")
    #expect(tab.findBar.summary == "Not found")
    await tab.find("")
    #expect(tab.findBar.summary.isEmpty)
  }
}
