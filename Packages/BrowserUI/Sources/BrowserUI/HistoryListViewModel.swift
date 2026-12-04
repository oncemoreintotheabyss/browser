import BrowserData
import Foundation
import Observation

/// The state and actions behind the history list: the visits matching what
/// is typed in its search field, newest first, and deleting them.
@MainActor
@Observable
final class HistoryListViewModel {
  /// How far back each choice in the Clear History menu reaches.
  enum ClearRange: CaseIterable, Identifiable {
    case lastHour
    case today
    case allTime

    var id: Self {
      self
    }

    var title: String {
      switch self {
      case .lastHour: "The Last Hour"
      case .today: "Today"
      case .allTime: "All History"
      }
    }
  }

  /// The most visits the list shows at once.
  static let limit = 500

  /// Text to find in a visited page's title or address. Empty shows the most
  /// recent visits.
  var searchText = ""

  private(set) var visits: [HistoryVisit] = []

  private let store: any HistoryStore

  init(store: any HistoryStore) {
    self.store = store
  }

  /// Reads the visits matching ``searchText`` from the store.
  func refresh() async {
    let text = searchText
    let visits =
      text.trimmingCharacters(in: .whitespaces).isEmpty
      ? try? await store.recentVisits(limit: Self.limit)
      : try? await store.visits(matching: text, limit: Self.limit)
    guard text == searchText, let visits else { return }

    self.visits = visits
  }

  func delete(_ visit: HistoryVisit) async {
    try? await store.deleteVisit(id: visit.id)
    await refresh()
  }

  /// Deletes the visits made in `range`, counted back from `now`.
  func clear(_ range: ClearRange, now: Date = .now, calendar: Calendar = .current) async {
    switch range {
    case .lastHour:
      try? await store.deleteVisits(in: now.addingTimeInterval(-3600)..<Date.distantFuture)
    case .today:
      try? await store.deleteVisits(in: calendar.startOfDay(for: now)..<Date.distantFuture)
    case .allTime:
      try? await store.deleteAllVisits()
    }
    await refresh()
  }
}
