public import Foundation

/// Where site icons are kept, one per host, so a page's icon can be shown
/// (in history, in bookmarks) without loading the page.
public protocol IconStore: Sendable {
  /// Keeps `data`, an image file's bytes, as the icon of the site `url` is
  /// on, replacing the one kept before. Does nothing for an address without
  /// a host.
  func saveIcon(_ data: Data, forPageAt url: URL) async throws

  /// The icon kept for the site `url` is on, or `nil` when there is none.
  func icon(forPageAt url: URL) async throws -> Data?
}
