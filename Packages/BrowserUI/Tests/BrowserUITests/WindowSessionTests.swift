import BrowserData
import Foundation
import Testing

@testable import BrowserUI

@MainActor
struct WindowSessionTests {
  let viewModel = BrowserWindowViewModel(
    engines: [FakeEngine(), HelloEngine()],
    searchProvider: .example
  )
  let swift = URL(string: "https://www.swift.org/")!
  let example = URL(string: "https://example.com/")!

  @Test
  func `a window saves its tabs in order, their engines, and the selected one`() throws {
    let first = try #require(viewModel.openTab(loading: swift))
    try #require(viewModel.openTab(engine: HelloEngine(), loading: example) != nil)
    try #require(viewModel.openTab() != nil)
    viewModel.selectTab(id: first.id)

    let saved = viewModel.savedWindow

    #expect(saved.tabs.map(\.url) == [swift, example, nil])
    #expect(
      saved.tabs.map(\.engineIdentifier) == [
        "test.BrowserUI.FakeEngine", "test.BrowserUI.HelloEngine", "test.BrowserUI.FakeEngine",
      ])
    #expect(saved.tabs.map(\.title) == ["", "hello", ""])
    #expect(saved.selectedTabIndex == 0)
  }

  @Test
  func `restoring a saved window opens its tabs with their engines and selection`() {
    let saved = SavedWindow(
      tabs: [
        SavedTab(url: swift, title: "Swift", engineIdentifier: "test.BrowserUI.HelloEngine"),
        SavedTab(url: example, title: "Example", engineIdentifier: "test.BrowserUI.FakeEngine"),
        SavedTab(url: nil, title: "", engineIdentifier: "test.BrowserUI.FakeEngine"),
      ],
      selectedTabIndex: 1
    )

    viewModel.restore(saved)

    #expect(viewModel.tabs.map(\.engineName) == ["Hello", "Fake", "Fake"])
    #expect(
      viewModel.tabs.map(\.addressText) == [swift.absoluteString, example.absoluteString, ""])
    #expect(viewModel.selectedTab?.id == viewModel.tabs[1].id)
    #expect(viewModel.savedWindow.tabs.map(\.url) == saved.tabs.map(\.url))
  }

  @Test
  func `a tab whose engine is gone is restored with the first engine`() {
    let saved = SavedWindow(
      tabs: [SavedTab(url: swift, title: "", engineIdentifier: "test.Gone")],
      selectedTabIndex: 7
    )

    viewModel.restore(saved)

    #expect(viewModel.tabs.map(\.engineName) == ["Fake"])
    #expect(viewModel.selectedTab?.id == viewModel.tabs.first?.id)
  }

  @Test
  func `restoring a window with no tabs leaves it as it was`() {
    viewModel.restore(SavedWindow(tabs: [], selectedTabIndex: nil))

    #expect(viewModel.tabs.isEmpty)
    #expect(!viewModel.hasNoTabsLeft)
  }

  @Test
  func `a new search provider reaches every tab`() throws {
    let tab = try #require(viewModel.openTab())

    viewModel.searchProvider = .bing
    tab.addressText = "swift"
    tab.submitAddress()

    #expect(tab.addressText == "https://www.bing.com/search?q=swift")
  }
}
