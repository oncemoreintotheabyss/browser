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

  /// `image`'s pixels as a canvas's `getImageData()` gives them: 8 bits per channel RGBA,
  /// not premultiplied, sRGB, one row after another from the top, `image.width` pixels to a
  /// row with nothing between rows. Empty when the image's bytes cannot be read.
  ///
  /// https://html.spec.whatwg.org/multipage/canvas.html#dom-context-2d-getimagedata
  public var unpremultipliedPixels: [UInt8] {
    guard let data = image.dataProvider?.data, let bytes = CFDataGetBytePtr(data) else {
      return []
    }
    let rowLength = image.width * 4
    var pixels: [UInt8] = []
    pixels.reserveCapacity(rowLength * image.height)
    for row in 0..<image.height {
      let start = row * image.bytesPerRow
      let rowBytes = UnsafeBufferPointer(start: bytes + start, count: rowLength)
      pixels.append(contentsOf: Self.unpremultiplied(rowBytes))
    }
    return pixels
  }

  /// Premultiplied RGBA pixels with each color divided by its alpha, rounded; a pixel with no
  /// alpha is transparent black.
  static func unpremultiplied(_ premultiplied: some Collection<UInt8>) -> [UInt8] {
    var pixels = Array(premultiplied)
    for start in stride(from: 0, to: pixels.count - 3, by: 4) {
      let alpha = Int(pixels[start + 3])
      guard alpha < 255 else { continue }
      for channel in start..<start + 3 {
        let color = alpha == 0 ? 0 : (Int(pixels[channel]) * 255 + alpha / 2) / alpha
        pixels[channel] = UInt8(min(color, 255))
      }
    }
    return pixels
  }
}
