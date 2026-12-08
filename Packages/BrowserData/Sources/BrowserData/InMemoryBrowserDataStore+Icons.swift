public import Foundation

extension InMemoryBrowserDataStore: IconStore {
  public func saveIcon(_ data: Data, forPageAt url: URL) {
    guard let key = IconKey.key(for: url) else { return }

    icons[key] = data
  }

  public func icon(forPageAt url: URL) -> Data? {
    IconKey.key(for: url).flatMap { icons[$0] }
  }
}
