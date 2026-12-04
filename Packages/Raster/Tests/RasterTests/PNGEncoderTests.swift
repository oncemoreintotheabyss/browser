import DisplayList
import Foundation
import Raster
import Testing

@Suite struct PNGEncoderTests {
  @Test func writesFileWithThePNGSignature() throws {
    let bitmap = try render(
      [.fill(left: 0, top: 0, width: 2, height: 2, color: .red)], width: 2, height: 2)

    let data = try PNGEncoder().encode(bitmap)

    #expect(data.prefix(8) == Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]))
  }

  @Test func opaquePixelsSurviveEncoding() throws {
    let bitmap = try render(
      [
        .fill(left: 0, top: 0, width: 4, height: 4, color: .white),
        .fill(left: 1, top: 0, width: 2, height: 3, color: .blue),
      ],
      width: 4,
      height: 4,
      scale: 2
    )
    let file = ReferenceImage.packageFolder.appending(
      path: ".build/png-encoder-tests/round-trip.png")

    try PNGFile.write(bitmap, to: file)
    let decoded = try PNGFile.read(file, scale: 2)

    #expect(decoded == bitmap)
  }
}
