import Foundation
import ImageIO

/// Decodes whole images with ImageIO.
public struct ImageDecoder: Sendable {
  /// The most pixels an image may have: 100 million, 400 MB decoded. A guard
  /// against small files that claim enormous sizes.
  public static let maximumPixelCount = 100_000_000

  /// The uniform type identifiers this decoder lets ImageIO decode.
  public static var supportedTypeIdentifiers: [String] { SupportedImageTypes.typeIdentifiers }

  public init() {}

  /// Decodes the primary image of `data`.
  ///
  /// - Parameters:
  ///   - mimeType: the type from `ImageSniffer`, if known. Only used to
  ///     refuse SVG; ImageIO recognizes formats by their bytes.
  ///   - orientation: the CSS `image-orientation` to decode for.
  public func decode(
    _ data: Data,
    mimeType: MIMEType? = nil,
    orientation: CSSImageOrientation = .fromImage
  ) throws(ImageDecodingError) -> DecodedImage {
    if let mimeType, mimeType.isXML {
      throw .unsupportedType(mimeType)
    }
    guard
      let source = CGImageSourceCreateWithData(data as CFData, SupportedImageTypes.sourceOptions)
    else { throw .undecodable }
    return try Self.decodePrimaryImage(of: source, orientation: orientation)
  }

  static func decodePrimaryImage(
    of source: CGImageSource,
    orientation: CSSImageOrientation
  ) throws(ImageDecodingError) -> DecodedImage {
    let index = CGImageSourceGetPrimaryImageIndex(source)
    guard let metadata = ImageMetadata(source: source, index: index) else { throw .undecodable }
    let pixels = metadata.pixelDimensions
    // Each side first, so that the product cannot overflow.
    guard pixels.width <= maximumPixelCount, pixels.height <= maximumPixelCount,
      pixels.width * pixels.height <= maximumPixelCount
    else { throw .tooLarge(pixels) }
    let renderer = FrameRenderer(orientation: orientation)
    guard let image = renderer.render(source: source, index: index, metadata: metadata) else {
      throw .undecodable
    }
    return DecodedImage(image: image, metadata: metadata, orientation: orientation)
  }
}
