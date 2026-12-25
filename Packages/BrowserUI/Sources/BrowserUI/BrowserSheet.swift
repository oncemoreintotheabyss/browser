/// A sheet a browser window can show over its tabs.
enum BrowserSheet: String, Identifiable {
  /// The bookmarks, to search, open, rename, and delete.
  case bookmarks

  /// The downloads, where there is no Downloads window (iOS).
  case downloads

  /// The history, to search, open, and delete.
  case history

  /// The likes, to search, open, rename, and delete.
  case likes

  /// The pages to read later, to search, open, rename, and delete.
  case readLater

  /// The settings, where there is no settings window (iOS).
  case settings

  var id: String {
    rawValue
  }
}
