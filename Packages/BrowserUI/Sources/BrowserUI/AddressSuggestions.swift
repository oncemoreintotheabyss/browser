import BrowserData
import Foundation
import Observation

/// The pages the address bar suggests for what is being typed, and which of
/// them the arrow keys have highlighted.
///
/// Bookmarks come first, then history, each page once; see
/// `HistoryStore.suggestedPages(matching:limit:)` for how history ranks.
@MainActor
@Observable
final class AddressSuggestions {
  /// The most suggestions shown at once.
  static let limit = 8

  /// The most of those that are bookmarks.
  static let bookmarkLimit = 3

  private(set) var items: [AddressSuggestion] = []

  /// The position in ``items`` of the highlighted suggestion, or `nil`
  /// when none is.
  private(set) var highlightedIndex: Int?

  private let store: any BrowserDataStore

  /// The text the last update was for; a slower update for older text is
  /// dropped.
  private var currentText = ""

  init(store: any BrowserDataStore) {
    self.store = store
  }

  var highlighted: AddressSuggestion? {
    highlightedIndex.map { items[$0] }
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

  /// Moves the highlight down one, from none to the first, stopping at the
  /// last.
  func moveHighlightDown() {
    guard !items.isEmpty else { return }

    highlightedIndex = min((highlightedIndex ?? -1) + 1, items.count - 1)
  }

  /// Moves the highlight up one; above the first, nothing is highlighted.
  func moveHighlightUp() {
    guard let highlightedIndex else { return }

    self.highlightedIndex = highlightedIndex > 0 ? highlightedIndex - 1 : nil
  }

  func clear() {
    currentText = ""
    items = []
    highlightedIndex = nil
  }
}
