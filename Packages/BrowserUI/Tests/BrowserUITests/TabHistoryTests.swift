import BrowserData
import Foundation
import Testing

@testable import BrowserUI

@MainActor
struct TabHistoryTests {
  let page = FakePage()
  let store = InMemoryBrowserDataStore()
  let swift = URL(string: "https://www.swift.org/")!
  let example = URL(string: "https://example.com/")!

  /// The visits recorded so far, newest first.
  private func visits() async -> [HistoryVisit] {
    await store.recentVisits(limit: 10)
  }

  @Test
  func `a page that finishes loading is recorded, then retitled when its title changes`() async {
    let tab = BrowserTabViewModel(
      engine: FakeEngine(), page: page, searchProvider: .example, history: store)

    tab.load(swift)
    page.finishLoading(title: "")
    let recorded = await eventually { await visits().count == 1 }
    page.finishLoading(title: "Swift.org")
    let retitled = await eventually { await visits().first?.title == "Swift.org" }

    #expect(recorded)
    #expect(retitled)
  }

  @Test
  func `a tab with no history records nothing`() async {
    let recordedPage = FakePage()
    let recordedTab = BrowserTabViewModel(
      engine: FakeEngine(), page: recordedPage, searchProvider: .example, history: store)
    let unrecordedTab = BrowserTabViewModel(
      engine: FakeEngine(), page: page, searchProvider: .example)

    unrecordedTab.load(swift)
    page.finishLoading(title: "Private")
    recordedTab.load(example)
    recordedPage.finishLoading(title: "Example")
    let recorded = await eventually { await visits().count == 1 }

    #expect(recorded)
    #expect(await visits().map(\.title) == ["Example"])
  }
}
