import Foundation

/// What a site's icon is kept under: the host of a page's address,
/// lowercased, or `nil` for an address without one.
enum IconKey {
  static func key(for url: URL) -> String? {
    guard let host = url.host(), !host.isEmpty else { return nil }

    return host.lowercased()
  }
}
