import BrowserData
import Foundation
import Testing

@testable import BrowserUI

@MainActor
struct HistoryListViewModelTests {
  let store = InMemoryBrowserDataStore()
  let viewModel: HistoryListViewModel
  let now = Date(timeIntervalSince1970: 1_800_000_000)
  let swift = URL(string: "https://www.swift.org/")!
  let example = URL(string: "https://example.com/")!

  init() {
    viewModel = HistoryListViewModel(store: store)
  }

  @Test
  func `with no search text the most recent visits are listed`() async {
    await store.recordVisit(url: swift, title: "Swift", at: now.addingTimeInterval(-60))
    await store.recordVisit(url: example, title: "Example", at: now)

    await viewModel.refresh()

    #expect(viewModel.visits.map(\.url) == [example, swift])
  }

  @Test
  func `search text narrows the list`() async {
    await store.recordVisit(url: swift, title: "Swift", at: now.addingTimeInterval(-60))
    await store.recordVisit(url: example, title: "Example", at: now)

    viewModel.searchText = "swift"
    await viewModel.refresh()

    #expect(viewModel.visits.map(\.url) == [swift])
  }

  @Test
  func `a deleted visit leaves the list`() async throws {
    await store.recordVisit(url: swift, title: "Swift", at: now)
    await viewModel.refresh()

    await viewModel.delete(try #require(viewModel.visits.first))

    #expect(viewModel.visits.isEmpty)
  }

  @Test
  func `clearing the last hour keeps older visits`() async {
    await store.recordVisit(url: swift, title: "Swift", at: now.addingTimeInterval(-7200))
    await store.recordVisit(url: example, title: "Example", at: now.addingTimeInterval(-60))

    await viewModel.clear(.lastHour, now: now)

    #expect(viewModel.visits.map(\.url) == [swift])
  }

  @Test
  func `clearing all history empties the list`() async {
    await store.recordVisit(url: swift, title: "Swift", at: now)

    await viewModel.clear(.allTime, now: now)

    #expect(viewModel.visits.isEmpty)
  }
}
