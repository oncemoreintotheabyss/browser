import Foundation
import Testing

@testable import Images

@Suite struct IncrementalDecodingTests {
  @Test func nothingYet() {
    let decoder = IncrementalImageDecoder()
    #expect(decoder.status == .readingHeader)
    #expect(decoder.metadata == nil)
    #expect(decoder.currentImage() == nil)
  }

  @Test func aFewBytes() throws {
    let data = try Fixtures.data("progressive.jpeg")
    let decoder = IncrementalImageDecoder()
    decoder.update(data.prefix(100), isFinal: false)
    #expect(decoder.status == .readingHeader)
    #expect(decoder.metadata == nil)
  }

  /// On macOS 27.2 ImageIO reports this file's size from about 800 bytes,
  /// once the first scan has begun.
  @Test func sizeBeforeImage() throws {
    let data = try Fixtures.data("progressive.jpeg")
    let decoder = IncrementalImageDecoder()
    decoder.update(data.prefix(data.count / 3), isFinal: false)
    #expect(decoder.status == .incomplete)
    #expect(decoder.metadata?.pixelDimensions == ImageDimensions(width: 128, height: 128))
  }

  @Test func partialImage() throws {
    let data = try Fixtures.data("progressive.jpeg")
    let decoder = IncrementalImageDecoder()
    decoder.update(data.prefix(data.count * 6 / 10), isFinal: false)
    #expect(decoder.status == .incomplete)
    let partial = try #require(decoder.currentImage())
    #expect(partial.naturalDimensions == ImageDimensions(width: 128, height: 128))
  }

  @Test func wholeImageInPieces() throws {
    let data = try Fixtures.data("progressive.jpeg")
    let decoder = IncrementalImageDecoder()
    for end in stride(from: 256, to: data.count, by: 256) {
      decoder.update(data.prefix(end), isFinal: false)
      #expect(decoder.status != .failed)
    }
    decoder.update(data, isFinal: true)
    #expect(decoder.status == .complete)
    let whole = try #require(decoder.currentImage())
    let reference = try ImageDecoder().decode(data)
    // The gradient's bottom right: red 254, green 254, blue 128.
    let pixel = try RGBA(of: whole.image, column: 127, row: 127)
    #expect(pixel == (try RGBA(of: reference.image, column: 127, row: 127)))
  }

  @Test func notAnImage() throws {
    let decoder = IncrementalImageDecoder()
    decoder.update(try Fixtures.data("not-an-image.txt"), isFinal: true)
    #expect(decoder.status == .failed)
    #expect(decoder.currentImage() == nil)
  }

  @Test func disallowedFormat() throws {
    let decoder = IncrementalImageDecoder()
    decoder.update(try Fixtures.data("rgba-4x2.tiff"), isFinal: true)
    #expect(decoder.status == .failed)
  }
}
