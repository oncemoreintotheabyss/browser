import CoreGraphics
import Foundation
import Testing

@testable import BrowserUI

/// The pixelated picture of a flagged page.
struct PixelatedImageTests {
  /// An image `width` by `height`, its left half black and its right white.
  private func halfBlackImage(width: Int, height: Int) throws -> CGImage {
    let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    let context = try #require(
      CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
        space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
    context.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    context.setFillColor(CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width / 2, height: height))
    return try #require(context.makeImage())
  }

  @Test
  func `an image becomes a few pixels in the same proportions`() throws {
    let image = try halfBlackImage(width: 400, height: 534)

    let pixelated = try #require(PixelatedImage.image(from: image, columns: 16))

    #expect(pixelated.width == 16)
    #expect(pixelated.height == 21)
  }

  @Test
  func `each pixel is the color of its part of the image`() throws {
    let image = try halfBlackImage(width: 400, height: 400)

    let pixelated = try #require(PixelatedImage.image(from: image, columns: 4))

    let bytes = try #require(pixelated.dataProvider?.data as Data?)
    #expect(bytes[0] < 20)
    #expect(bytes[3 * 4] > 235)
  }

  @Test
  func `a very wide image still has a row`() throws {
    let image = try halfBlackImage(width: 400, height: 2)

    #expect(PixelatedImage.image(from: image, columns: 16)?.height == 1)
  }
}
