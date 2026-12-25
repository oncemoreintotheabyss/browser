import BrowserData
import EngineInterface
import Foundation
import Testing

@testable import BrowserUI

/// A page is not heard while it is covered.
@MainActor
struct CoveredPageSilenceTests {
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
  func `flagging a page silences it, and unflagging lets it be heard`() async {
    await actions.toggle(.flag)
    #expect(await becomes(silent: true))

    await actions.toggle(.flag)
    #expect(await becomes(silent: false))
  }

  @Test
  func `showing a flagged page lets it be heard, until it is covered again`() async {
    await actions.toggle(.flag)
    #expect(await becomes(silent: true))

    tab.showCoveredPage()
    #expect(await becomes(silent: false))

    window.show(swift)
    #expect(await eventually { tab.uncoveredURL == nil })
    tab.goBack()
    #expect(await becomes(silent: true))
  }

  @Test
  func `coming to a flagged page silences it while it loads, and leaving lifts that`() async {
    await model.pageActions.toggle(.flag, forPageAt: swift)

    window.show(swift)
    #expect(await becomes(silent: true))
    #expect(tab.isLoading)

    tab.goBack()
    #expect(await becomes(silent: false))
  }

  @Test
  func `a covered page stays silent behind the error of a page that failed`() async throws {
    await actions.toggle(.flag)
    #expect(await becomes(silent: true))

    let page = try #require(tab.page as? FakePage)
    page.failLoading(
      with: NavigationFailure(reason: .cannotFindHost, url: swift, description: "No such host"))

    #expect(tab.navigationFailure != nil)
    #expect(!(await becomes(silent: false, within: .milliseconds(100))))
  }

  @Test
  func `a covered page is silent in the engine the tab switches to`() async {
    await actions.toggle(.flag)
    #expect(await becomes(silent: true))

    tab.switchEngine(to: FakeEngine(identifier: "test.BrowserUI.OtherEngine"))

    #expect(await becomes(silent: true))
  }

  private func becomes(silent: Bool, within timeout: Duration = .seconds(2)) async -> Bool {
    await eventually(timeout: timeout) { tab.page.isMediaSuspended == silent }
  }
}
