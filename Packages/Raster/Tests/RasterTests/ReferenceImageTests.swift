import CoreGraphics
import DisplayList
import Raster
import Testing

/// Draws the DisplayList package's fixtures and compares each with a PNG in
/// `Tests/Fixtures/ReferenceImages/`.
///
/// Antialiasing and font rendering vary a little between OS versions and
/// machines, so a comparison allows a per-channel tolerance and a share of
/// pixels beyond it. Geometry gets a tight allowance; text a looser one.
///
/// To write the reference images again after an intended change:
///
///     RASTER_RECORD_REFERENCE_IMAGES=1 script/test
@Suite struct ReferenceImageTests {
  static let scales = [1.0, 2.0]

  static let geometry = ["boxes", "clips-and-transforms", "gradients", "images"].flatMap { name in
    scales.map { scale in
      ReferenceImage(name: name, scale: scale, channelTolerance: 8, differingShare: 0.001)
    }
  }

  static let text = ["glyph-clips", "shadows", "synthetic-styles", "text-lines"].flatMap { name in
    scales.map { scale in
      ReferenceImage(name: name, scale: scale, channelTolerance: 48, differingShare: 0.01)
    }
  }

  @Test(arguments: geometry + text)
  func matchesReference(reference: ReferenceImage) throws {
    let bitmap = try CoreGraphicsRasterizer().render(
      reference.displayList(),
      size: ReferenceImage.size,
      scale: reference.scale,
      resources: Self.resources()
    )

    try reference.check(bitmap)
  }

  /// Image 1 of `images.json`: 4 pixels wide and 2 tall, each a different
  /// color. Image 2 is deliberately missing.
  static func resources() throws -> RasterResources {
    let pixels: [[UInt8]] = [
      [255, 0, 0, 255], [0, 255, 0, 255], [0, 0, 255, 255], [255, 255, 255, 255],
      [0, 0, 0, 255], [255, 255, 0, 255], [0, 255, 255, 255], [255, 0, 255, 255],
    ]
    let image = try Bitmap(width: 4, height: 2, scale: 1, bytes: pixels.flatMap(\.self)).makeImage()
    return RasterResources(images: [ImageIdentifier(rawValue: 1): image])
  }
}
