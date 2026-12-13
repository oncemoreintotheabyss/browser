import EngineInterface
import Foundation
import Testing

@testable import BrowserUI

/// The snapshot of a tab's page that the tabs drawer's thumbnails show.
@MainActor
struct TabSnapshotTests {
  let page = FakePage()

  private func makeTab() -> BrowserTabViewModel {
    BrowserTabViewModel(engine: FakeEngine(), page: page, searchProvider: .example)
  }

  @Test
  func `a tab with nothing loaded has no snapshot`() async {
    let tab = makeTab()

    await tab.refreshSnapshot()

    #expect(tab.snapshot == nil)
  }

  @Test
  func `a snapshot is the top of the page, a tablet's portrait, 400 pixels wide`() async throws {
    let tab = makeTab()
    tab.load(try #require(URL(string: "https://www.swift.org/")))
    page.finishLoading(title: "Swift")

    await tab.refreshSnapshot()

    #expect(tab.snapshot?.width == 400)
    #expect(tab.snapshot?.height == 534)
    #expect(page.snapshotCount == 1)
  }
}
