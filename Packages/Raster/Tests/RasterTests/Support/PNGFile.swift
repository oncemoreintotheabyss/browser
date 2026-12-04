import CoreGraphics
import Foundation
import ImageIO
import Raster

/// Reads and writes PNG files as bitmaps, for reference images.
enum PNGFile {
  struct Unreadable: Error {
    let path: String
  }

  /// The pixels of a PNG file, as a bitmap at the given scale.
  static func read(_ file: URL, scale: Double) throws -> Bitmap {
    guard
      let source = CGImageSourceCreateWithURL(file as CFURL, nil),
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
      throw Unreadable(path: file.path())
    }
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    guard let data = context.data else { throw Unreadable(path: file.path()) }

    let count = image.width * image.height * Bitmap.bytesPerPixel
    let bytes = [UInt8](UnsafeRawBufferPointer(start: data, count: count))
    return Bitmap(width: image.width, height: image.height, scale: scale, bytes: bytes)
  }

  /// Writes a bitmap as a PNG file, creating the folder it goes in.
  static func write(_ bitmap: Bitmap, to file: URL) throws {
    let folder = file.deletingLastPathComponent()
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try PNGEncoder().encode(bitmap).write(to: file)
  }
}
