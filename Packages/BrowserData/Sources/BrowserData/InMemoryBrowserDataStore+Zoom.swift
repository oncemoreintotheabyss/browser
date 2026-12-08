public import Foundation

extension InMemoryBrowserDataStore: ZoomStore {
  public func saveZoom(_ zoom: Double, forPageAt url: URL) {
    guard let key = SiteKey.key(for: url) else { return }

    zoomLevels[key] = zoom == 1 ? nil : zoom
  }

  public func zoom(forPageAt url: URL) -> Double? {
    SiteKey.key(for: url).flatMap { zoomLevels[$0] }
  }
}
