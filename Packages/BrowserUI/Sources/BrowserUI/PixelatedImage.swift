import CoreGraphics

/// An image reduced to a few pixels. Drawn large without smoothing, it is a
/// pixelated picture of the original.
enum PixelatedImage {
  /// `image` drawn `columns` pixels wide, and as many tall as keep its
  /// proportions, each pixel the color of its part of the image. `nil` when
  /// it cannot be drawn.
  static func image(from image: CGImage, columns: Int) -> CGImage? {
    let rows = Double(columns) * Double(image.height) / Double(image.width)
    let height = max(1, Int(rows.rounded()))
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
      let context = CGContext(
        data: nil, width: columns, height: height, bitsPerComponent: 8, bytesPerRow: 0,
        space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return nil }

    context.interpolationQuality = .high
    context.draw(image, in: CGRect(x: 0, y: 0, width: columns, height: height))
    return context.makeImage()
  }
}
