import BrowserData
import Foundation
import Observation

/// The pages the address bar suggests for what is being typed, and which of
/// them the arrow keys have highlighted.
///
/// Bookmarks rank first, then history, each page once, and the best is
/// shown next to the field (see ``AddressSuggestionPlacement``); see
/// `HistoryStore.suggestedPages(matching:limit:)` for how history ranks.
@MainActor
@Observable
final class AddressSuggestions {
  /// The most suggestions shown at once.
  static let limit = 8

  /// The most of those that are bookmarks.
  static let bookmarkLimit = 3

  /// The suggestions, best first.
  private(set) var items: [AddressSuggestion] = []

  /// The position in ``items`` of the highlighted suggestion, or `nil`
  /// when none is.
  private(set) var highlightedIndex: Int?

  let placement: AddressSuggestionPlacement

  private let store: any BrowserDataStore

  /// The text the last update was for; a slower update for older text is
  /// dropped.
  private var currentText = ""

  init(store: any BrowserDataStore, placement: AddressSuggestionPlacement = .platform) {
    self.store = store
    self.placement = placement
  }

  var highlighted: AddressSuggestion? {
    highlightedIndex.map { items[$0] }
  }

  /// The suggestions from top to bottom as shown, the best next to the
  /// field.
  var shownItems: [AddressSuggestion] {
    switch placement {
    case .aboveField: items.reversed()
    case .belowField: items
    }
  }

  /// Finds suggestions for `text`. A store that fails suggests nothing.
  func update(for text: String) async {
    currentText = text
    let bookmarks = (try? await store.bookmarks(matching: text, limit: Self.bookmarkLimit)) ?? []
    let pages = (try? await store.suggestedPages(matching: text, limit: Self.limit)) ?? []
    guard text == currentText else { return }

    let bookmarkSuggestions = bookmarks.compactMap { item in
      item.url.map { AddressSuggestion(url: $0, title: item.title, source: .bookmark) }
    }
    let historySuggestions = pages.map {
      AddressSuggestion(url: $0.url, title: $0.title, source: .history)
    }
    var seen: Set<URL> = []
    items = Array(
      (bookmarkSuggestions + historySuggestions).filter { seen.insert($0.url).inserted }
        .prefix(Self.limit)
    )
    highlightedIndex = nil
  }

  /// Moves the highlight down one. From none it starts at the top.
  func moveHighlightDown() {
    switch placement {
    case .aboveField: moveHighlightTowardField(fromNone: items.indices.last)
    case .belowField: moveHighlightAwayFromField()
    }
  }

  /// Moves the highlight up one. Above the field, from none it starts at
  /// the best; below it, from none it stays none.
  func moveHighlightUp() {
    switch placement {
    case .aboveField: moveHighlightAwayFromField()
    case .belowField: moveHighlightTowardField(fromNone: nil)
    }
  }

  /// From none to the best, then to worse ones, stopping at the worst.
  private func moveHighlightAwayFromField() {
    guard !items.isEmpty else { return }

    highlightedIndex = min((highlightedIndex ?? -1) + 1, items.count - 1)
  }

  /// To better ones; past the best, back to none.
  private func moveHighlightTowardField(fromNone start: Int?) {
    guard let highlightedIndex else {
      self.highlightedIndex = start
      return
    }

    self.highlightedIndex = highlightedIndex > 0 ? highlightedIndex - 1 : nil
  }

  func clear() {
    currentText = ""
    items = []
    highlightedIndex = nil
  }
}
