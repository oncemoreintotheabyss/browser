import CoreGraphics
import DisplayList

/// Images.
extension Painter {
  /// Draws the part of an image inside `source` (in the image's pixels)
  /// scaled to fill `destination`. An image the resources do not have, or
  /// an empty rectangle, draws nothing.
  func draw(_ identifier: ImageIdentifier, source: Rectangle, destination: Rectangle) {
    guard let image = resources.images[identifier] else { return }
    let source = CGRect(source).standardized
    let destination = CGRect(destination).standardized
    guard !source.isEmpty, !destination.isEmpty else { return }

    context.saveGState()
    context.clip(to: destination)
    if source == source.integral, let part = image.cropping(to: source) {
      // The usual case, a source on whole pixels: only those pixels are
      // sampled, so nothing outside the source bleeds into the edges.
      drawUpright(part, in: destination)
    } else {
      drawUpright(image, in: image.frame(placing: source, on: destination))
    }
    context.restoreGState()
  }

  /// CoreGraphics draws images with their first row at the largest `y`. The
  /// context's `y` grows downward, so turn the image over in place.
  private func drawUpright(_ image: CGImage, in frame: CGRect) {
    context.saveGState()
    context.translateBy(x: frame.minX, y: frame.maxY)
    context.scaleBy(x: 1, y: -1)
    context.draw(image, in: CGRect(origin: .zero, size: frame.size))
    context.restoreGState()
  }
}

extension CGImage {
  /// Where the whole image lands when its `source` part lands on
  /// `destination`.
  fileprivate func frame(placing source: CGRect, on destination: CGRect) -> CGRect {
    let horizontalScale = destination.width / source.width
    let verticalScale = destination.height / source.height
    return CGRect(
      x: destination.minX - source.minX * horizontalScale,
      y: destination.minY - source.minY * verticalScale,
      width: Double(width) * horizontalScale,
      height: Double(height) * verticalScale
    )
  }
}
