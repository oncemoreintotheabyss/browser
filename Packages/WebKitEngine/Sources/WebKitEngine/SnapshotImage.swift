import CoreGraphics
import Foundation
import ImageIO

/// Turns the image file WebKit exports for a snapshot into the picture
/// `Page.snapshot(of:width:)` promises: exactly as many pixels as asked.
/// WebKit's snapshot width is in points, so on a 2x display its image is
/// twice as wide.
enum SnapshotImage {
  /// The first image in `data`, drawn `width` by `height` pixels; nil when
  /// `data` holds no image.
  static func image(from data: Data, width: Int, height: Int) -> CGImage? {
    guard width > 0, height > 0,
      let source = CGImageSourceCreateWithData(data as CFData, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else { return nil }
    guard image.width != width || image.height != height else { return image }

    return resized(image, width: width, height: height)
  }

  private static func resized(_ image: CGImage, width: Int, height: Int) -> CGImage? {
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
      let context = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
        space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return nil }

    context.interpolationQuality = .high
    context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
    return context.makeImage()
  }
}
