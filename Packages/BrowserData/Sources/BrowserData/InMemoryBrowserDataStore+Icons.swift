public import Foundation

extension InMemoryBrowserDataStore: IconStore {
  public func saveIcon(_ data: Data, forPageAt url: URL) {
    guard let key = SiteKey.key(for: url) else { return }

    icons[key] = data
  }

  public func icon(forPageAt url: URL) -> Data? {
    SiteKey.key(for: url).flatMap { icons[$0] }
  }
}
