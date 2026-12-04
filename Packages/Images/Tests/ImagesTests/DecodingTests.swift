import CoreGraphics
import Foundation
import Testing

@testable import Images

@Suite struct DecodingTests {
  let decoder = ImageDecoder()

  /// The fixtures' eight colors, in rows of four.
  static let opaqueQuad: [RGBA] = [.red, .green, .blue, .white, .black, .yellow, .cyan, .magenta]
  static let translucentQuad: [RGBA] = [
    .red, .green, .blue, .white, .black, .yellow, .cyan, .transparent,
  ]

  @Test(arguments: [
    ("rgba-4x2.png", "public.png", 1, translucentQuad, 0),
    ("rgb-4x2.gif", "com.compuserve.gif", 1, opaqueQuad, 0),
    ("rgb-4x2.bmp", "com.microsoft.bmp", 1, opaqueQuad, 0),
    ("rgb-32x16.jpeg", "public.jpeg", 8, opaqueQuad, 8),
    ("rgb-32x16.avif", "public.avif", 8, opaqueQuad, 24),
    ("rgb-32x16.heic", "public.heic", 8, opaqueQuad, 24),
  ])
  func decodesEachFormat(
    _ name: String, _ typeIdentifier: String, _ blockSize: Int, _ colors: [RGBA], _ tolerance: Int
  ) throws {
    let decoded = try decoder.decode(Fixtures.data(name))
    #expect(decoded.metadata.typeIdentifier == typeIdentifier)
    #expect(
      decoded.metadata.pixelDimensions
        == ImageDimensions(width: 4 * blockSize, height: 2 * blockSize))
    for (index, expected) in colors.enumerated() {
      let column = (index % 4) * blockSize + blockSize / 2
      let row = (index / 4) * blockSize + blockSize / 2
      let actual = try RGBA(of: decoded.image, column: column, row: row)
      #expect(
        actual.isClose(to: expected, tolerance: tolerance), "\(name) block \(index): \(actual)")
    }
  }

  @Test func decodesICO() throws {
    let decoded = try decoder.decode(Fixtures.data("rgba-16x16.ico"))
    #expect(decoded.metadata.typeIdentifier == "com.microsoft.ico")
    #expect(decoded.naturalDimensions == ImageDimensions(width: 16, height: 16))
    #expect(try RGBA(of: decoded.image, column: 0, row: 0) == .red)
    #expect(try RGBA(of: decoded.image, column: 15, row: 15) == .transparent)
  }

  /// WebP has no ImageIO encoder, so the fixture is web-platform-tests'.
  @Test func decodesWebP() throws {
    let decoded = try decoder.decode(Fixtures.wptData("images/webp-animated.webp"))
    #expect(decoded.metadata.typeIdentifier == "org.webmproject.webp")
    #expect(decoded.naturalDimensions == ImageDimensions(width: 11, height: 29))
    #expect(decoded.metadata.frameCount == 3)
  }

  @Test func outputIsPremultipliedRGBAInSRGB() throws {
    let image = try decoder.decode(Fixtures.data("rgb-32x16.jpeg")).image
    #expect(image.bitsPerComponent == 8)
    #expect(image.bitsPerPixel == 32)
    #expect(image.alphaInfo == .premultipliedLast)
    #expect(image.colorSpace?.name == CGColorSpace.sRGB)
  }

  @Test func reportsAlpha() throws {
    #expect(try decoder.decode(Fixtures.data("rgba-4x2.png")).metadata.hasAlpha)
    #expect(try !decoder.decode(Fixtures.data("rgb-32x16.jpeg")).metadata.hasAlpha)
  }

  @Test func convertsWideGamutToSRGB() throws {
    let decoded = try decoder.decode(Fixtures.data("display-p3-red.png"))
    #expect(decoded.metadata.colorProfileName == "Display P3")
    let pixel = try RGBA(of: decoded.image, column: 0, row: 0)
    #expect(pixel.isClose(to: .red, tolerance: 2), "\(pixel)")
  }

  @Test(arguments: ["rgba-4x2.tiff", "rgb-32x16.jp2", "not-an-image.txt", "green-4x2.svg"])
  func refusesWhatIsNotAllowed(_ name: String) throws {
    #expect(throws: ImageDecodingError.undecodable) { try decoder.decode(Fixtures.data(name)) }
  }

  @Test func refusesSVG() throws {
    let svg = try #require(MIMEType(parsing: "image/svg+xml"))
    #expect(throws: ImageDecodingError.unsupportedType(svg)) {
      try decoder.decode(Fixtures.data("green-4x2.svg"), mimeType: svg)
    }
  }

  @Test func refusesDamagedData() throws {
    #expect(throws: ImageDecodingError.undecodable) {
      try decoder.decode(Fixtures.wptData("images/broken.png"))
    }
  }
}
