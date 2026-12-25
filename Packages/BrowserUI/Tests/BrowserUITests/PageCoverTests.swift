import BrowserData
import Foundation
import Testing

@testable import BrowserUI

/// A flagged page is covered until shown, and again once the tab leaves it.
@MainActor
struct PageCoverTests {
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

  init() throws {
    window = model.openWindow()
    actions = PageActions(window: window, model: model)
    tab = try #require(window.selectedTab)
  }

  @Test
  func `flagging the page covers it at once, and unflagging uncovers it`() async {
    #expect(!tab.isCovered)

    await actions.toggle(.flag)
    #expect(tab.isCovered)

    await actions.toggle(.flag)
    #expect(!tab.isCovered)
  }

  @Test
  func `coming to a flagged page covers it while it is still loading`() async {
    await model.pageActions.toggle(.flag, forPageAt: swift)

    window.show(swift)

    #expect(tab.isLoading)
    #expect(tab.isCovered)
  }

  @Test
  func `showing a flagged page uncovers it in that tab only, and keeps the flag`() async throws {
    await actions.toggle(.flag)
    let other = try #require(window.openTab(loading: home))

    tab.showCoveredPage()

    #expect(!tab.isCovered)
    #expect(other.isCovered)
    #expect(model.pageActions.isOn(.flag, forPageAt: home))
  }

  @Test
  func `reloading keeps a shown page uncovered`() async {
    await actions.toggle(.flag)
    tab.showCoveredPage()

    tab.reload()

    #expect(!tab.isCovered)
  }

  @Test
  func `going back to a page that was shown covers it again`() async {
    await actions.toggle(.flag)
    tab.showCoveredPage()

    window.show(swift)
    #expect(await eventually { tab.uncoveredURL == nil })
    tab.goBack()

    #expect(tab.pageURL == home)
    #expect(tab.isCovered)
  }

  @Test
  func `a flagged page is covered at any place in it`() async throws {
    let comments = try #require(URL(string: "#comments", relativeTo: home)?.absoluteURL)
    await actions.toggle(.flag)

    window.show(comments)
    #expect(tab.isCovered)

    await actions.toggle(.flag)
    #expect(!tab.isCovered)

    window.show(home)
    #expect(!tab.isCovered)
  }

  @Test
  func `a shown page stays uncovered when the tab goes to another place in it`() async throws {
    let comments = try #require(URL(string: "#comments", relativeTo: home)?.absoluteURL)
    await actions.toggle(.flag)
    tab.showCoveredPage()

    window.show(comments)
    #expect(!(await eventually(timeout: .milliseconds(100)) { tab.isCovered }))

    window.show(swift)
    #expect(await eventually { tab.uncoveredURL == nil })
    window.show(comments)
    #expect(tab.isCovered)
  }

  @Test
  func `flagging a page again covers it, though it was shown before`() async {
    await actions.toggle(.flag)
    tab.showCoveredPage()
    await actions.toggle(.flag)

    await actions.toggle(.flag)

    #expect(tab.isCovered)
  }

  @Test
  func `the snapshot of a flagged page stays covered after the tab has left it`() async throws {
    await actions.toggle(.flag)
    await tab.refreshSnapshot()
    #expect(tab.isSnapshotCovered)

    window.show(swift)

    #expect(!tab.isCovered)
    #expect(tab.isSnapshotCovered)

    await tab.refreshSnapshot()

    #expect(!tab.isSnapshotCovered)
  }
}
