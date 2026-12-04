import Testing

@testable import Images

/// web-platform-tests' `density-size-correction`, at the commit
/// `script/bootstrap` pins.
@Suite struct WPTDensityCorrectionTests {
  struct Case: Sendable, CustomStringConvertible {
    let width: Int
    let height: Int
    let preferred: (width: Int?, height: Int?)
    let resolution: (x: Double?, y: Double?)
    let unit: Int?
    let valid: Bool

    var description: String {
      "\(width)x\(height) preferred \(preferred) resolution \(resolution) unit \(unit ?? 0)"
    }
  }

  /// Ported from `density-corrected-natural-size.html`, which writes these
  /// tags into a JPEG with piexif and reads `naturalWidth` and
  /// `naturalHeight`. A rational resolution of 72000000/2000000 is 36.
  static let naturalSizeCases: [Case] = [
    Case(width: 10, height: 20, preferred: (20, 40), resolution: (36, 36), unit: 2, valid: true),
    Case(width: 10, height: 20, preferred: (2, 4), resolution: (360, 360), unit: 2, valid: true),
    Case(width: 10, height: 20, preferred: (20, 10), resolution: (36, 144), unit: 2, valid: true),
    Case(width: 10, height: 20, preferred: (10, 40), resolution: (72, 36), unit: 2, valid: true),
    Case(width: 30, height: 30, preferred: (90, 30), resolution: (24, 72), unit: 2, valid: true),
    Case(
      width: 10, height: 20, preferred: (20, 40),
      resolution: (72 * 1_000_000 / (2 * 1_000_000), 72 * 10_000_000 / (2 * 10_000_000)),
      unit: 2, valid: true),
    Case(width: 10, height: 20, preferred: (20, 30), resolution: (36, 36), unit: 2, valid: false),
    Case(width: 10, height: 20, preferred: (33, 40), resolution: (36, 36), unit: 2, valid: false),
    Case(width: 10, height: 20, preferred: (nil, 40), resolution: (36, 36), unit: 2, valid: false),
    Case(width: 10, height: 20, preferred: (20, nil), resolution: (36, 36), unit: 2, valid: false),
    Case(width: 30, height: 30, preferred: (90, 30), resolution: (nil, 72), unit: 2, valid: false),
    Case(width: 30, height: 30, preferred: (90, 30), resolution: (24, nil), unit: 2, valid: false),
    Case(width: 30, height: 30, preferred: (90, 30), resolution: (24, 72), unit: 1, valid: false),
    Case(
      width: 3, height: 3, preferred: (50, 2_000_000), resolution: (nil, nil), unit: nil,
      valid: false),
  ]

  @Test(arguments: naturalSizeCases)
  func naturalSize(_ testCase: Case) {
    let pixelDimensions: ImageDimensions? =
      if let width = testCase.preferred.width, let height = testCase.preferred.height {
        ImageDimensions(width: width, height: height)
      } else {
        nil
      }
    let metadata = ImageMetadata(
      typeIdentifier: "public.jpeg",
      pixelDimensions: ImageDimensions(width: testCase.width, height: testCase.height),
      orientation: .topLeft,
      exifResolution: EXIFResolution(
        pixelDimensions: pixelDimensions,
        xResolution: testCase.resolution.x,
        yResolution: testCase.resolution.y,
        resolutionUnit: testCase.unit
      ),
      hasAlpha: false,
      colorProfileName: nil,
      frameCount: 1
    )
    let expected =
      testCase.valid
      ? pixelDimensions : ImageDimensions(width: testCase.width, height: testCase.height)
    #expect(metadata.naturalDimensions() == expected)
  }

  /// The images of `density-corrected-size-img.html` and
  /// `density-corrected-image-svg.html`, with the sizes their references
  /// draw them at. The one with orientation 6 is corrected, then turned.
  @Test(arguments: [
    ("exif-resolution-none.jpg", 100, 50),
    ("exif-resolution-valid-hires.jpg", 50, 25),
    ("exif-resolution-valid-lores.jpg", 200, 100),
    ("exif-resolution-valid-non-uniform.jpg", 50, 100),
    ("exif-resolution-with-orientation.jpg", 100, 200),
    ("exif-resolution-preapplied-hires.jpg", 50, 25),
    ("exif-resolution-preapplied-lores.jpg", 200, 100),
    ("exif-resolution-preapplied-non-uniform.jpg", 50, 100),
  ])
  func resourceImages(_ name: String, _ width: Int, _ height: Int) throws {
    let data = try Fixtures.wptData("density-size-correction/resources/\(name)")
    let decoded = try ImageDecoder().decode(data)
    #expect(decoded.naturalDimensions == ImageDimensions(width: width, height: height))
  }
}
