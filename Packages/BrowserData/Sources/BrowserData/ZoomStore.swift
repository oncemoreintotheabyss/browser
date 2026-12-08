public import Foundation

/// Where page zoom is remembered, one level per site (host), so a site
/// opens at the zoom it was last given.
public protocol ZoomStore: Sendable {
  /// Remembers `zoom` for the site `url` is on; a zoom of 1 forgets it.
  /// Does nothing for an address without a host.
  func saveZoom(_ zoom: Double, forPageAt url: URL) async throws

  /// The zoom remembered for the site `url` is on, or `nil` for none.
  func zoom(forPageAt url: URL) async throws -> Double?
}
