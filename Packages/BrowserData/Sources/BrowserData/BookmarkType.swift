/// Why a page was kept. A page can have a bookmark of each type.
public enum BookmarkType: String, CaseIterable, Hashable, Sendable {
  /// Kept to find again, in folders the person orders.
  case bookmark

  /// Kept because the person likes it.
  case like

  /// Kept until it has been read.
  case readLater
}
