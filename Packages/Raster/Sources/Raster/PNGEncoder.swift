import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Encodes bitmaps as PNG files with ImageIO.
public struct PNGEncoder: Sendable {
  /// Creates an encoder.
  public init() {}

  /// The bytes of a PNG file holding the bitmap's pixels.
  ///
  /// - Throws: ``RasterError/encodingFailed`` when ImageIO cannot write the
  ///   image.
  public func encode(_ bitmap: Bitmap) throws -> Data {
    let image = try bitmap.makeImage()
    let data = NSMutableData()
    let type = UTType.png.identifier as CFString
    guard let destination = CGImageDestinationCreateWithData(data, type, 1, nil) else {
      throw RasterError.encodingFailed
    }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else {
      throw RasterError.encodingFailed
    }
    return data as Data
  }
}
