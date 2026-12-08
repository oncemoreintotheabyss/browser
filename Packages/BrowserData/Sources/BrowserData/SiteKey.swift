import Foundation

/// What a site's icon and zoom are kept under: the host of a page's
/// address, lowercased, or `nil` for an address without one.
enum SiteKey {
  static func key(for url: URL) -> String? {
    guard let host = url.host(), !host.isEmpty else { return nil }

    return host.lowercased()
  }
}
