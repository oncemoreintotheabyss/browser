import EngineInterface
import Foundation
import Testing

@testable import BrowserUI

@MainActor
struct BrowserWindowViewModelTests {
  let viewModel = BrowserWindowViewModel(
    engines: [FakeEngine(), HelloEngine()],
    searchProvider: .example
  )

  @Test
  func `a new window has no tabs`() {
    #expect(viewModel.tabs.isEmpty)
    #expect(viewModel.selectedTab == nil)
  }

  @Test
  func `opening a tab selects it and renders it with the first engine`() throws {
    let tab = try #require(viewModel.openTab())

    #expect(viewModel.tabs.map(\.id) == [tab.id])
    #expect(viewModel.selectedTab?.id == tab.id)
    #expect(tab.engineName == "Fake")
    #expect(tab.addressText.isEmpty)
  }

  @Test
  func `a tab can be opened at a URL`() throws {
    let url = try #require(URL(string: "https://example.com/"))

    let tab = try #require(viewModel.openTab(loading: url))

    #expect(tab.addressText == "https://example.com/")
    #expect(tab.isLoading)
  }

  @Test
  func `only a tab opened without a URL asks for the address bar`() throws {
    let url = try #require(URL(string: "https://example.com/"))

    let loadingTab = try #require(viewModel.openTab(loading: url))
    let emptyTab = try #require(viewModel.openTab())

    #expect(!loadingTab.isAddressBarFocusRequested)
    #expect(emptyTab.isAddressBarFocusRequested)
  }

  @Test
  func `each tab is rendered by the engine chosen for it`() throws {
    let url = try #require(URL(string: "https://example.com/"))

    let fakeTab = try #require(viewModel.openTab(engine: FakeEngine(), loading: url))
    let helloTab = try #require(viewModel.openTab(engine: HelloEngine(), loading: url))

    #expect(viewModel.tabs.map(\.engineName) == ["Fake", "Hello"])
    #expect(fakeTab.title == "example.com")
    #expect(helloTab.title == "hello")
  }

  @Test
  func `each tab owns its own page`() throws {
    let first = try #require(viewModel.openTab())
    let second = try #require(viewModel.openTab())

    first.load(try #require(URL(string: "https://example.com/first")))

    #expect(first.addressText == "https://example.com/first")
    #expect(second.addressText.isEmpty)
  }

  @Test
  func `a new tab opens after the selected tab`() throws {
    let first = try #require(viewModel.openTab())
    let second = try #require(viewModel.openTab())
    viewModel.selectTab(id: first.id)

    let third = try #require(viewModel.openTab())

    #expect(viewModel.tabs.map(\.id) == [first.id, third.id, second.id])
  }

  @Test
  func `the engine choice is offered only when there is more than one engine`() {
    let single = BrowserWindowViewModel(engines: [FakeEngine()], searchProvider: .example)

    #expect(viewModel.offersEngineChoice)
    #expect(!single.offersEngineChoice)
  }

  @Test
  func `a window with no engines cannot open a tab`() {
    let empty = BrowserWindowViewModel(engines: [], searchProvider: .example)

    #expect(empty.openTab() == nil)
    #expect(empty.tabs.isEmpty)
  }

  @Test
  func `selecting a tab that is not in the window changes nothing`() throws {
    let tab = try #require(viewModel.openTab())

    viewModel.selectTab(id: UUID())

    #expect(viewModel.selectedTab?.id == tab.id)
  }

  @Test
  func `next and previous move through the tabs and wrap around`() throws {
    let first = try #require(viewModel.openTab())
    let second = try #require(viewModel.openTab())
    let third = try #require(viewModel.openTab())
    #expect(viewModel.selectedTab?.id == third.id)

    viewModel.selectNextTab()
    #expect(viewModel.selectedTab?.id == first.id)

    viewModel.selectNextTab()
    #expect(viewModel.selectedTab?.id == second.id)

    viewModel.selectPreviousTab()
    viewModel.selectPreviousTab()
    #expect(viewModel.selectedTab?.id == third.id)
  }

  @Test
  func `next and previous do nothing in a window with no tabs`() {
    viewModel.selectNextTab()
    viewModel.selectPreviousTab()

    #expect(viewModel.selectedTab == nil)
  }

  @Test
  func `closing the selected tab selects the tab that takes its place`() throws {
    let first = try #require(viewModel.openTab())
    let second = try #require(viewModel.openTab())
    let third = try #require(viewModel.openTab())
    viewModel.selectTab(id: second.id)

    viewModel.closeSelectedTab()

    #expect(viewModel.tabs.map(\.id) == [first.id, third.id])
    #expect(viewModel.selectedTab?.id == third.id)
  }

  @Test
  func `closing the last tab in the row selects the one before it`() throws {
    let first = try #require(viewModel.openTab())
    let second = try #require(viewModel.openTab())

    viewModel.closeTab(id: second.id)

    #expect(viewModel.selectedTab?.id == first.id)
  }

  @Test
  func `closing a tab that is not selected keeps the selection`() throws {
    let first = try #require(viewModel.openTab())
    let second = try #require(viewModel.openTab())

    viewModel.closeTab(id: first.id)

    #expect(viewModel.tabs.map(\.id) == [second.id])
    #expect(viewModel.selectedTab?.id == second.id)
  }

  @Test
  func `closing the only tab leaves the window with nothing to show`() throws {
    try #require(viewModel.openTab() != nil)
    #expect(!viewModel.hasNoTabsLeft)

    viewModel.closeSelectedTab()

    #expect(viewModel.tabs.isEmpty)
    #expect(viewModel.selectedTab == nil)
    #expect(viewModel.hasNoTabsLeft)
  }

  @Test
  func `a window that has never had a tab is not one whose tabs have all been closed`() {
    #expect(!viewModel.hasNoTabsLeft)
  }

  @Test
  func `closing every tab at once leaves the window with nothing to show`() throws {
    try #require(viewModel.openTab() != nil)
    try #require(viewModel.openTab() != nil)

    viewModel.closeAllTabs()

    #expect(viewModel.tabs.isEmpty)
    #expect(viewModel.hasNoTabsLeft)
  }
}
