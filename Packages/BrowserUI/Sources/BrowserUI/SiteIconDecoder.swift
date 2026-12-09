import CoreGraphics
import Foundation
import ImageIO

/// Turns an icon file's bytes into an image to draw.
enum SiteIconDecoder {
  /// The width, in pixels, icons are decoded at: a 16-point icon at 3x, or
  /// a 32-point one at 2x. SwiftUI scales it down to where it is shown.
  static let pixelSize = 64

  /// The image in `data` (the largest in an ICO file), scaled down to fit
  /// `maxPixelSize`, or `nil` when `data` is not an image.
  static func image(from data: Data, maxPixelSize: Int = pixelSize) -> CGImage? {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }

    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
      kCGImageSourceCreateThumbnailWithTransform: true,
    ]
    return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
  }
}
