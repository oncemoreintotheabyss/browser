import Foundation

extension InMemoryBrowserDataStore {
  /// Deletes the icons of sites that no page in history and no bookmark is
  /// on, as the SQLite store does.
  func deleteUnusedIcons() {
    let urls = Array(pages.keys) + bookmarkItemsByID.values.compactMap(\.url)
    let usedHosts = Set(urls.compactMap(SiteKey.key))
    icons = icons.filter { usedHosts.contains($0.key) }
  }
}
