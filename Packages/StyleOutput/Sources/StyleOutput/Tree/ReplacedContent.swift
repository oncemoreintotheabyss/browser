/// What a replaced element shows in place of children: today, an image
/// (`<img>`).
///
/// A replaced element's content is outside the scope of CSS formatting; it
/// has natural dimensions Layout sizes it from
/// ([CSS 2, section 3.1](https://drafts.csswg.org/css2/#replaced-element);
/// [CSS Images 3, section 4.1](https://drafts.csswg.org/css-images-3/#natural-dimensions)).
/// Whoever builds the tree has loaded and decoded the image already, or has
/// not yet, or failed: an element is replaced either way, and only its size
/// and picture depend on the image.
///
/// In JSON, `"replaced": { "image": 1, "naturalWidth": 4, "naturalHeight": 2 }`
/// on an element node, with `pixelWidth` and `pixelHeight` when they
/// differ from the natural size; an image not loaded is `"replaced": {}`.
public struct ReplacedContent: Sendable, Hashable, Codable {
  private enum CodingKeys: String, CodingKey, CaseIterable {
    case image
    case naturalHeight
    case naturalWidth
    case pixelHeight
    case pixelWidth
  }

  /// The image to draw, as a number the tree's builder chose: Paint draws
  /// it as `DisplayList.ImageIdentifier(rawValue: image)`, and whoever
  /// rasters the display list is given the image under that number. Nil
  /// when there is nothing to draw (not loaded yet, or broken).
  public var image: UInt64?

  /// The natural width in CSS pixels (HTML's, after density correction),
  /// or nil when the content has none.
  public var naturalWidth: Double?

  /// The natural height in CSS pixels, or nil when the content has none.
  public var naturalHeight: Double?

  /// The image's width in its own pixels, which is what a display list's
  /// `drawImage` source rectangle is in. It differs from `naturalWidth`
  /// when HTML corrects the natural size for density (EXIF resolution, or
  /// a `srcset` density). Nil means the same as `naturalWidth`.
  public var pixelWidth: Double?

  /// The image's height in its own pixels. Nil means the same as
  /// `naturalHeight`.
  public var pixelHeight: Double?

  /// Creates replaced content. With no arguments, an image that has not
  /// loaded: nothing to draw and no natural dimensions.
  public init(
    image: UInt64? = nil,
    naturalWidth: Double? = nil,
    naturalHeight: Double? = nil,
    pixelWidth: Double? = nil,
    pixelHeight: Double? = nil
  ) {
    self.image = image
    self.naturalWidth = naturalWidth
    self.naturalHeight = naturalHeight
    self.pixelWidth = pixelWidth
    self.pixelHeight = pixelHeight
  }

  /// The natural aspect ratio, width over height, when both natural
  /// dimensions are known and not zero.
  public var naturalAspectRatio: Double? {
    guard let naturalWidth, let naturalHeight, naturalWidth > 0, naturalHeight > 0 else {
      return nil
    }
    return naturalWidth / naturalHeight
  }

  public init(from decoder: any Decoder) throws {
    try UnknownKeys.reject(in: decoder) { CodingKeys(rawValue: $0) != nil }
    let container = try decoder.container(keyedBy: CodingKeys.self)
    image = try container.decodeIfPresent(UInt64.self, forKey: .image)
    naturalWidth = try container.decodeIfPresent(Double.self, forKey: .naturalWidth)
    naturalHeight = try container.decodeIfPresent(Double.self, forKey: .naturalHeight)
    pixelWidth = try container.decodeIfPresent(Double.self, forKey: .pixelWidth)
    pixelHeight = try container.decodeIfPresent(Double.self, forKey: .pixelHeight)
  }
}
