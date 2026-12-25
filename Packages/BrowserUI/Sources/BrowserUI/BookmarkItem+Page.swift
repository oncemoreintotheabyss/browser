import BrowserData
import Foundation

extension BookmarkItem {
  /// The title a page is kept under: its own, or its host when it has none.
  static func title(for url: URL, titled pageTitle: String) -> String {
    pageTitle.isEmpty ? (url.host() ?? url.absoluteString) : pageTitle
  }

  /// Whether this is a page whose title or address contains `text`,
  /// ignoring case.
  func isPage(matching text: String) -> Bool {
    guard let url else { return false }

    return title.localizedStandardContains(text)
      || url.absoluteString.localizedStandardContains(text)
  }
}
