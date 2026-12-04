import Foundation
import ImageIO

/// Decodes an image while its bytes arrive, so that a page can show what has
/// loaded so far.
///
/// Not `Sendable`: it holds a `CGImageSource`, which ImageIO does not
/// promise is safe to use from two threads at once. Keep one decoder on one
/// thread or actor; the `DecodedImage`s it hands out are `Sendable`.
public final class IncrementalImageDecoder {
  /// How far decoding has got.
  public enum Status: Sendable, Hashable {
    /// Not enough bytes to know the type and size.
    case readingHeader
    /// The size is known; the image is partly decoded.
    case incomplete
    /// Every byte has arrived and the image is whole.
    case complete
    /// The bytes are not an image this package decodes, or are damaged.
    case failed
  }

  private let source = CGImageSourceCreateIncremental(SupportedImageTypes.sourceOptions)
  private let orientation: CSSImageOrientation
  private var isFinal = false
  private var hasData = false

  public init(orientation: CSSImageOrientation = .fromImage) {
    self.orientation = orientation
  }

  /// Gives the decoder every byte received so far (not just the new ones),
  /// and whether that is all of them.
  public func update(_ data: Data, isFinal: Bool) {
    self.isFinal = isFinal
    hasData = hasData || !data.isEmpty
    CGImageSourceUpdateData(source, data as CFData, isFinal)
  }

  public var status: Status {
    // With no data, ImageIO says the data is invalid.
    guard hasData else { return isFinal ? .failed : .readingHeader }
    return switch CGImageSourceGetStatus(source) {
    case .statusComplete: isFinal ? .complete : .incomplete
    case .statusIncomplete: metadata == nil ? .readingHeader : .incomplete
    case .statusReadingHeader: .readingHeader
    case .statusUnknownType where !isFinal: .readingHeader
    case .statusUnexpectedEOF where !isFinal: .incomplete
    default: .failed
    }
  }

  /// The metadata of the primary image, once its header has arrived.
  public var metadata: ImageMetadata? {
    ImageMetadata(source: source, index: CGImageSourceGetPrimaryImageIndex(source))
  }

  /// The primary image as far as it has been decoded, or `nil` before there
  /// is anything to show. Each call decodes again from the bytes so far.
  public func currentImage() -> DecodedImage? {
    try? ImageDecoder.decodePrimaryImage(of: source, orientation: orientation)
  }
}
