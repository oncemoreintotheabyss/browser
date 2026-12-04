import CoreGraphics
import Foundation
import ImageIO
import Raster

/// Where the fixtures are, and how to read and compare reference images.
enum ReferenceImage {
  /// This package's `Tests/Fixtures/` folder, found from this file's path.
  static let fixtures = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures")

  /// The `Packages/` folder.
  static let packages =
    fixtures
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  /// Whether the tests were asked to write what they drew over the
  /// reference images: `RECORD_REFERENCE_IMAGES=1 script/test`. Look at
  /// every one before committing.
  static let isRecording = ProcessInfo.processInfo.environment["RECORD_REFERENCE_IMAGES"] == "1"

  struct Unreadable: Error {
    let path: String
  }

  /// The pixels of a PNG, in a bitmap's layout.
  static func bitmap(png data: Data, scale: Double) throws -> Bitmap {
    guard
      let source = CGImageSourceCreateWithData(data as CFData, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
      let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
      let context = CGContext(
        data: nil,
        width: image.width,
        height: image.height,
        bitsPerComponent: 8,
        bytesPerRow: image.width * Bitmap.bytesPerPixel,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
      )
    else {
      throw Unreadable(path: "PNG data")
    }
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    guard let pixels = context.data else { throw Unreadable(path: "PNG data") }
    let count = image.width * image.height * Bitmap.bytesPerPixel
    let bytes = [UInt8](UnsafeRawBufferPointer(start: pixels, count: count))
    return Bitmap(width: image.width, height: image.height, scale: scale, bytes: bytes)
  }

  /// How many pixels of two bitmaps of the same size have a channel that
  /// differs by more than `channelTolerance`.
  static func differingPixels(_ actual: Bitmap, _ expected: Bitmap, channelTolerance: Int) -> Int {
    var differing = 0
    for offset in stride(from: 0, to: actual.bytes.count, by: Bitmap.bytesPerPixel) {
      for channel in offset..<(offset + Bitmap.bytesPerPixel)
      where abs(Int(actual.bytes[channel]) - Int(expected.bytes[channel])) > channelTolerance {
        differing += 1
        break
      }
    }
    return differing
  }
}
