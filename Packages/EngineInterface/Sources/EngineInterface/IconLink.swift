public import Foundation

/// An icon a document names with `<link rel="icon">` or
/// `<link rel="apple-touch-icon">`. Engines find these in their own way and
/// rank them with ``ranked(_:pixelSize:pageURL:)``, so every engine picks a
/// page's icon by the same rules.
public struct IconLink: Equatable, Sendable {
  /// The size, in pixels, engines ask for: a 16-point icon at 3x, or a
  /// 32-point one at 2x, with room to scale down.
  public static let preferredPixelSize = 64

  /// The size an Apple touch icon is taken to be when it does not say.
  static let touchIconPixelSize = 180

  /// The icon's address, resolved against the document's base URL.
  public let url: URL

  /// The link's `rel` attribute.
  public let rel: String

  /// The link's `sizes` attribute, or `nil` when it has none.
  public let sizes: String?

  public init(url: URL, rel: String, sizes: String?) {
    self.url = url
    self.rel = rel
    self.sizes = sizes
  }

  /// Whether a `rel` attribute names a site icon: one of its words is
  /// `icon`, or it is an Apple touch icon.
  public static func isIconRel(_ rel: String) -> Bool {
    let words = rel.lowercased().split(whereSeparator: \.isWhitespace)
    return words.contains { $0 == "icon" || $0.hasPrefix("apple-touch-icon") }
  }

  /// The widths listed in `sizes` (`16x16 32x32`), largest last. Empty for
  /// `any` or no sizes.
  public var pixelSizes: [Int] {
    let entries = sizes?.lowercased().split(whereSeparator: \.isWhitespace) ?? []
    return entries.compactMap { entry in
      entry.split(separator: "x").first.flatMap { Int($0) }
    }
    .sorted()
  }

  /// The icon's size for ranking: the smallest listed size that is at least
  /// `pixelSize`, else the largest listed, else the touch icon's size for a
  /// touch icon, else `nil`.
  func rankingSize(for pixelSize: Int) -> Int? {
    let sizes = pixelSizes
    if let fitting = sizes.first(where: { $0 >= pixelSize }) { return fitting }
    if let largest = sizes.last { return largest }
    return isTouchIcon ? Self.touchIconPixelSize : nil
  }

  var isTouchIcon: Bool {
    rel.lowercased().contains("apple-touch-icon")
  }

  /// Whether the icon is an SVG file, by its URL's extension, or an SVG
  /// `data:` URL.
  public var isVector: Bool {
    url.pathExtension.lowercased() == "svg"
      || url.absoluteString.lowercased().hasPrefix("data:image/svg+xml")
  }
}
