import CoreGraphics

/// An image decoded for drawing, with what it says about itself.
///
/// `CGImage` is immutable and declared `Sendable` by CoreGraphics, so this
/// value crosses threads as it is.
public struct DecodedImage: Sendable {
  /// The primary frame: 8 bits per channel RGBA, premultiplied, sRGB, turned
  /// as the CSS orientation it was decoded for says. A partial image from an
  /// incremental decoder has its missing rows filled by ImageIO.
  public let image: CGImage
  public let metadata: ImageMetadata
  /// The orientation `image` was decoded for.
  public let orientation: CSSImageOrientation

  /// Natural dimensions in CSS pixels at a pixel density of 1.
  public var naturalDimensions: ImageDimensions {
    metadata.naturalDimensions(orientation: orientation)
  }

  /// Bytes `image` holds in memory.
  public var byteCount: Int { image.bytesPerRow * image.height }
}
