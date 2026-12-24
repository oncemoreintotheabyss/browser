import Testing

@testable import Images

/// A decoded image's pixels as a canvas's `getImageData()` reads them (#2506).
@Suite struct UnpremultipliedPixelsTests {
  @Test func givesEachPixelAsUnpremultipliedRGBAInRows() throws {
    let decoded = try ImageDecoder().decode(Fixtures.data("rgba-4x2.png"))
    let pixels = decoded.unpremultipliedPixels

    #expect(pixels.count == 4 * 2 * 4)
    let expected: [[UInt8]] = [
      [255, 0, 0, 255], [0, 255, 0, 255], [0, 0, 255, 255], [255, 255, 255, 255],
      [0, 0, 0, 255], [255, 255, 0, 255], [0, 255, 255, 255], [0, 0, 0, 0],
    ]
    for (index, color) in expected.enumerated() {
      #expect(Array(pixels[index * 4..<index * 4 + 4]) == color, "pixel \(index)")
    }
  }

  @Test func undoesPremultiplication() {
    #expect(DecodedImage.unpremultiplied([64, 32, 0, 128]) == [128, 64, 0, 128])
    #expect(DecodedImage.unpremultiplied([200, 0, 0, 0]) == [0, 0, 0, 0])
    #expect(DecodedImage.unpremultiplied([1, 2, 3, 255]) == [1, 2, 3, 255])
  }
}
