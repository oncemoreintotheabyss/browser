public import Foundation

/// A page's site icon, as the engine fetched it: the address it came from
/// and the image's bytes, in a format the system's image decoders read
/// (PNG, ICO, JPEG, GIF, WebP). The app decodes it at the size it shows.
public struct PageIcon: Equatable, Sendable {
  /// Where the icon was fetched from.
  public let url: URL

  /// The image file's bytes.
  public let data: Data

  public init(url: URL, data: Data) {
    self.url = url
    self.data = data
  }
}
