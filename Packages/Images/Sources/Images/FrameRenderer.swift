import CoreGraphics
import ImageIO

/// Decodes one frame of an image source into the form Raster draws fastest
/// and the cache can measure: 8 bits per channel RGBA, premultiplied, sRGB,
/// turned by the EXIF orientation when asked.
struct FrameRenderer {
  let orientation: CSSImageOrientation

  /// The frame at `index`, or `nil` when ImageIO cannot produce it yet.
  func render(source: CGImageSource, index: Int, metadata: ImageMetadata) -> CGImage? {
    guard let decoded = decode(source: source, index: index, metadata: metadata) else { return nil }
    return Self.convertToSRGB(decoded)
  }

  private func decode(source: CGImageSource, index: Int, metadata: ImageMetadata) -> CGImage? {
    guard orientation == .fromImage, metadata.orientation != .topLeft else {
      return CGImageSourceCreateImageAtIndex(source, index, nil)
    }
    // ImageIO applies the EXIF orientation itself when it makes a
    // "thumbnail" with a transform; one as large as the image is the image.
    let largestSide = max(metadata.pixelDimensions.width, metadata.pixelDimensions.height)
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: largestSide,
    ]
    return CGImageSourceCreateThumbnailAtIndex(source, index, options as CFDictionary)
  }

  /// Draws `image` into a new sRGB bitmap. CoreGraphics converts from the
  /// image's color space; colors outside sRGB are clipped.
  static func convertToSRGB(_ image: CGImage) -> CGImage? {
    guard let srgb = CGColorSpace(name: CGColorSpace.sRGB),
      let context = CGContext(
        data: nil,
        width: image.width,
        height: image.height,
        bitsPerComponent: 8,
        bytesPerRow: image.width * 4,
        space: srgb,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
      )
    else { return nil }
    context.interpolationQuality = .none
    context.setBlendMode(.copy)
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    return context.makeImage()
  }
}
