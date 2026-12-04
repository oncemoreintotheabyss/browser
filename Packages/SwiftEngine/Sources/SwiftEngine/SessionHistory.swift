import WebURL

/// The entries a page has shown, oldest first, and which one it shows now:
/// a much smaller session history than the HTML standard's, with one entry
/// per committed navigation or fragment navigation, and no state but the
/// address, the document, and the scroll position.
///
/// https://html.spec.whatwg.org/multipage/document-sequences.html#tn-session-history-entries
struct SessionHistory: Equatable {
  private(set) var entries: [SessionHistoryEntry] = []

  /// The entry being shown, or nil before anything has loaded.
  private(set) var currentIndex: Int?

  var current: SessionHistoryEntry? {
    currentIndex.map { entries[$0] }
  }

  /// The entry before the current one, if there is one.
  var previousIndex: Int? {
    guard let currentIndex, currentIndex > 0 else { return nil }
    return currentIndex - 1
  }

  /// The entry after the current one, if there is one.
  var nextIndex: Int? {
    guard let currentIndex, currentIndex + 1 < entries.count else { return nil }
    return currentIndex + 1
  }

  var canGoBack: Bool { previousIndex != nil }

  var canGoForward: Bool { nextIndex != nil }

  /// Adds an entry for `url` shown by `document` after the current one,
  /// dropping any entries that were after it, and makes it current.
  mutating func push(_ url: WebURL, document: Int) {
    let kept = currentIndex.map { $0 + 1 } ?? 0
    entries.removeSubrange(kept...)
    entries.append(SessionHistoryEntry(url: url, document: document))
    currentIndex = entries.count - 1
  }

  /// Makes the entry at `index` current, recording `url` as where it ended
  /// up (a redirect may have changed it) and `document` as what shows it.
  mutating func move(to index: Int, url: WebURL, document: Int) {
    entries[index].url = url
    replaceDocument(of: index, with: document)
    currentIndex = index
  }

  /// Records `url` and `document` for the current entry, after a reload.
  /// Pushes them when there is no current entry.
  mutating func replaceCurrent(with url: WebURL, document: Int) {
    guard let currentIndex else { return push(url, document: document) }
    entries[currentIndex].url = url
    replaceDocument(of: currentIndex, with: document)
  }

  /// Records where the current entry's document is scrolled, as it is left.
  mutating func saveScrollPosition(_ position: Double) {
    guard let currentIndex else { return }
    entries[currentIndex].scrollPosition = position
  }

  /// Gives `document` to the entry at `index` and to every entry that
  /// shared its old document, as the standard's entries share a document
  /// state.
  private mutating func replaceDocument(of index: Int, with document: Int) {
    let old = entries[index].document
    for position in entries.indices where entries[position].document == old {
      entries[position].document = document
    }
  }
}
