import CoreGraphics
import Foundation

extension Bitmap {
  /// The bitmap as a CoreGraphics image, for display or encoding.
  ///
  /// - Throws: ``RasterError/encodingFailed`` when CoreGraphics refuses the
  ///   pixel data.
  public func makeImage() throws -> CGImage {
    let data = Data(bytes) as CFData
    guard
      let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
      let provider = CGDataProvider(data: data),
      let image = CGImage(
        width: width,
        height: height,
        bitsPerComponent: 8,
        bitsPerPixel: 8 * Self.bytesPerPixel,
        bytesPerRow: width * Self.bytesPerPixel,
        space: colorSpace,
        bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
        provider: provider,
        decode: nil,
        shouldInterpolate: true,
        intent: .defaultIntent
      )
    else {
      throw RasterError.encodingFailed
    }
    return image
  }
}
