import CoreGraphics
import DisplayList
import Raster
import Testing

/// Images drawn pixel for pixel are exact.
@Suite struct ImageTests {
  static let identifier = ImageIdentifier(rawValue: 1)

  /// Two rows of two pixels: red, green over blue, white.
  static func resources() throws -> RasterResources {
    let bytes: [UInt8] = [
      255, 0, 0, 255, 0, 255, 0, 255,
      0, 0, 255, 255, 255, 255, 255, 255,
    ]
    let image = try Bitmap(width: 2, height: 2, scale: 1, bytes: bytes).makeImage()
    return RasterResources(images: [identifier: image])
  }

  @Test func drawsImageTheRightWayUp() throws {
    let whole = Rectangle(left: 0, top: 0, width: 2, height: 2)
    let bitmap = try render(
      [
        .drawImage(
          image: Self.identifier, source: whole,
          destination: Rectangle(left: 1, top: 1, width: 2, height: 2))
      ],
      width: 4,
      height: 4,
      resources: Self.resources()
    )

    #expect(bitmap.pixel(column: 1, row: 1) == .red)
    #expect(bitmap.pixel(column: 2, row: 1) == .green)
    #expect(bitmap.pixel(column: 1, row: 2) == .blue)
    #expect(bitmap.pixel(column: 2, row: 2) == .white)
    #expect(bitmap.count(of: .clear) == 12)
  }

  @Test func drawsOnlyTheSourcePartOfTheImage() throws {
    let bottomRow = Rectangle(left: 0, top: 1, width: 2, height: 1)
    let bitmap = try render(
      [
        .drawImage(
          image: Self.identifier, source: bottomRow,
          destination: Rectangle(left: 0, top: 0, width: 2, height: 1))
      ],
      width: 2,
      height: 1,
      resources: Self.resources()
    )

    #expect(bitmap.pixel(column: 0, row: 0) == .blue)
    #expect(bitmap.pixel(column: 1, row: 0) == .white)
  }

  @Test func scalesOnePixelToFillTheDestination() throws {
    let topLeftPixel = Rectangle(left: 0, top: 0, width: 1, height: 1)
    let bitmap = try render(
      [
        .drawImage(
          image: Self.identifier, source: topLeftPixel,
          destination: Rectangle(left: 0, top: 0, width: 8, height: 8))
      ],
      width: 8,
      height: 8,
      resources: Self.resources()
    )

    #expect(bitmap.count(of: .red) == 64)
  }

  @Test func skipsImageItWasNotGiven() throws {
    let whole = Rectangle(left: 0, top: 0, width: 2, height: 2)
    let bitmap = try render(
      [.drawImage(image: ImageIdentifier(rawValue: 404), source: whole, destination: whole)],
      width: 2,
      height: 2,
      resources: Self.resources()
    )

    #expect(bitmap.count(of: .clear) == 4)
  }
}
