import Foundation
import ImageIO

/// Decodes the frames of an animated image one at a time, when they are
/// due, so that a long animation never holds all its frames in memory.
///
/// Not `Sendable`, for the same reason as `IncrementalImageDecoder`: it holds
/// a `CGImageSource`. The frames it returns are `Sendable`.
public final class AnimationDecoder {
  public let timeline: AnimationTimeline
  private let source: CGImageSource
  private let orientation: CSSImageOrientation

  /// Returns `nil` for data that decodes but is not animated; throws for
  /// data that does not decode.
  public init?(_ data: Data, orientation: CSSImageOrientation = .fromImage)
    throws(ImageDecodingError)
  {
    guard
      let source = CGImageSourceCreateWithData(data as CFData, SupportedImageTypes.sourceOptions),
      CGImageSourceGetType(source) != nil
    else { throw .undecodable }
    guard let timeline = AnimationProperties.timeline(of: source) else { return nil }
    self.source = source
    self.timeline = timeline
    self.orientation = orientation
  }

  public var frameCount: Int { timeline.frameDurations.count }

  /// The frame at `index`, at the size of the whole canvas. Compositing a
  /// partial frame over the ones before it is left to ImageIO and untested:
  /// no fixture has partial frames yet.
  public func frame(at index: Int) throws(ImageDecodingError) -> DecodedImage {
    guard (0..<frameCount).contains(index),
      let metadata = ImageMetadata(source: source, index: index)
    else { throw .undecodable }
    let renderer = FrameRenderer(orientation: orientation)
    guard let image = renderer.render(source: source, index: index, metadata: metadata) else {
      throw .undecodable
    }
    return DecodedImage(image: image, metadata: metadata, orientation: orientation)
  }
}
