import Testing

@testable import Images

@Suite struct OrientationTests {
  let decoder = ImageDecoder()

  @Test func fromImageTurnsThePixels() throws {
    let decoded = try decoder.decode(Fixtures.data("orientation-6.jpeg"))
    #expect(decoded.metadata.orientation == .rightTop)
    #expect(decoded.metadata.pixelDimensions == ImageDimensions(width: 32, height: 16))
    #expect(decoded.naturalDimensions == ImageDimensions(width: 16, height: 32))
    #expect(decoded.image.width == 16)
    #expect(decoded.image.height == 32)
    // A quarter turn clockwise: the stored top row (red, green, blue, white)
    // is the right column, top to bottom; the stored bottom row the left.
    let right: [RGBA] = [.red, .green, .blue, .white]
    let left: [RGBA] = [.black, .yellow, .cyan, .magenta]
    for (block, expected) in right.enumerated() {
      let pixel = try RGBA(of: decoded.image, column: 12, row: block * 8 + 4)
      #expect(pixel.isClose(to: expected, tolerance: 8), "right \(block): \(pixel)")
    }
    for (block, expected) in left.enumerated() {
      let pixel = try RGBA(of: decoded.image, column: 4, row: block * 8 + 4)
      #expect(pixel.isClose(to: expected, tolerance: 8), "left \(block): \(pixel)")
    }
  }

  @Test func noneKeepsThePixelsAsStored() throws {
    let decoded = try decoder.decode(Fixtures.data("orientation-6.jpeg"), orientation: .none)
    #expect(decoded.naturalDimensions == ImageDimensions(width: 32, height: 16))
    #expect(decoded.image.width == 32)
    let pixel = try RGBA(of: decoded.image, column: 4, row: 4)
    #expect(pixel.isClose(to: .red, tolerance: 8), "\(pixel)")
  }

  @Test func quarterTurnsExchangeWidthAndHeight() {
    let exchanging = EXIFOrientation.allCases.filter(\.exchangesWidthAndHeight)
    #expect(exchanging == [.leftTop, .rightTop, .rightBottom, .leftBottom])
  }
}
