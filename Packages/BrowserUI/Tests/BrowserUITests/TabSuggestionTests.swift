import BrowserData
import Foundation
import Testing

@testable import BrowserUI

@MainActor
struct TabSuggestionTests {
  let page = FakePage()
  let store = InMemoryBrowserDataStore()
  let tab: BrowserTabViewModel
  let swift = URL(string: "https://www.swift.org/")!
  let forums = URL(string: "https://forums.swift.org/")!

  init() async {
    let time = Date(timeIntervalSince1970: 1_800_000_000)
    await store.recordVisit(url: swift, title: "Swift", at: time)
    await store.recordVisit(url: forums, title: "Swift Forums", at: time)
    tab = BrowserTabViewModel(
      engine: FakeEngine(), page: page, searchProvider: .example, suggestionStore: store)
  }

  @Test
  func `typing shows suggestions, and Return opens the highlighted one`() async throws {
    tab.addressText = "swift"
    let suggested = await eventually { tab.visibleSuggestions.count == 2 }

    #expect(suggested)
    #expect(tab.moveSuggestionHighlightDown())
    #expect(tab.moveSuggestionHighlightDown())
    let highlighted = try #require(tab.highlightedSuggestion)
    tab.submitAddress()

    #expect(page.currentURL == highlighted.url)
    #expect(tab.visibleSuggestions.isEmpty)
  }

  @Test
  func `with nothing highlighted, Return loads what was typed`() async {
    tab.addressText = "swift.org"
    _ = await eventually { !tab.visibleSuggestions.isEmpty }

    tab.submitAddress()

    #expect(page.currentURL == URL(string: "https://swift.org"))
  }

  @Test
  func `leaving the address bar or pressing Escape hides the suggestions`() async {
    tab.addressText = "swift"
    _ = await eventually { !tab.visibleSuggestions.isEmpty }

    #expect(tab.dismissSuggestions())
    #expect(tab.visibleSuggestions.isEmpty)
    #expect(tab.addressText == "swift")
    #expect(!tab.dismissSuggestions())

    tab.addressText = "swift"
    _ = await eventually { !tab.visibleSuggestions.isEmpty }
    tab.discardTypedAddress()
    #expect(tab.visibleSuggestions.isEmpty)
  }

  @Test
  func `the text field writing back the address it shows is not typing`() async {
    tab.load(swift)

    tab.addressText = swift.absoluteString

    #expect(tab.typedAddress == nil)
    #expect(tab.visibleSuggestions.isEmpty)
  }

  @Test
  func `the arrow keys are left to the text field when there are no suggestions`() {
    #expect(!tab.moveSuggestionHighlightDown())
    #expect(!tab.moveSuggestionHighlightUp())
  }
}
