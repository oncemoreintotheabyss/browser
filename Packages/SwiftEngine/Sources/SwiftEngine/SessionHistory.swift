import WebURL

/// The addresses a page has shown, oldest first, and which one it shows now:
/// a much smaller session history than the HTML standard's, with one entry
/// per committed navigation and no state but the URL.
///
/// https://html.spec.whatwg.org/multipage/document-sequences.html#tn-session-history-entries
struct SessionHistory: Equatable {
  private(set) var entries: [WebURL] = []

  /// The entry being shown, or nil before anything has loaded.
  private(set) var currentIndex: Int?

  var current: WebURL? {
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

  /// Adds an entry after the current one, dropping any entries that were
  /// after it, and makes it current.
  mutating func push(_ url: WebURL) {
    let kept = currentIndex.map { $0 + 1 } ?? 0
    entries.removeSubrange(kept...)
    entries.append(url)
    currentIndex = entries.count - 1
  }

  /// Makes the entry at `index` current, recording `url` as where it ended
  /// up (a redirect may have changed it).
  mutating func move(to index: Int, url: WebURL) {
    entries[index] = url
    currentIndex = index
  }

  /// Records `url` as the current entry's address, after a reload. Pushes it
  /// when there is no current entry.
  mutating func replaceCurrent(with url: WebURL) {
    guard let currentIndex else { return push(url) }
    entries[currentIndex] = url
  }
}
