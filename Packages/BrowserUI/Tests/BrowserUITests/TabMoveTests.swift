import Foundation
import Testing

@testable import BrowserUI

/// Moving a tab to another place among its window's tabs.
@MainActor
struct TabMoveTests {
  let window = BrowserWindowViewModel(engines: [FakeEngine()], searchProvider: .example)
  let first: BrowserTabViewModel
  let second: BrowserTabViewModel
  let third: BrowserTabViewModel

  init() throws {
    first = try #require(window.openTab(loading: URL(string: "https://example.com/1")!))
    second = try #require(window.openTab(loading: URL(string: "https://example.com/2")!))
    third = try #require(window.openTab(loading: URL(string: "https://example.com/3")!))
  }

  private var order: [BrowserTabViewModel.ID] {
    window.tabs.map(\.id)
  }

  @Test
  func `a tab moves down, up, and to the end`() {
    window.moveTab(id: first.id, before: third.id)
    #expect(order == [second.id, first.id, third.id])

    window.moveTab(id: third.id, before: second.id)
    #expect(order == [third.id, second.id, first.id])

    window.moveTab(id: third.id, before: nil)
    #expect(order == [second.id, first.id, third.id])
  }

  @Test
  func `moving a tab leaves the same one selected`() {
    window.selectTab(id: second.id)

    window.moveTab(id: second.id, before: first.id)
    #expect(window.selectedTab?.id == second.id)

    window.moveTab(id: third.id, before: second.id)
    #expect(window.selectedTab?.id == second.id)
  }

  @Test
  func `the new order is what the session saves`() {
    window.moveTab(id: third.id, before: first.id)

    #expect(window.savedWindow.tabs.compactMap(\.url?.lastPathComponent) == ["3", "1", "2"])
    #expect(window.savedWindow.selectedTabIndex == 0)
  }

  @Test
  func `a move before itself, or with a tab not in the window, changes nothing`() {
    window.moveTab(id: second.id, before: second.id)
    window.moveTab(id: UUID(), before: first.id)
    window.moveTab(id: first.id, before: UUID())

    #expect(order == [first.id, second.id, third.id])
  }
}
