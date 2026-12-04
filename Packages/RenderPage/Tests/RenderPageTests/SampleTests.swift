import DisplayList
import Foundation
import Raster
import RenderPage
import Testing

/// The sample pages, from styled tree to PNG through every stage, compared
/// with their reference images.
@Suite struct SampleTests {
  struct Sample: Sendable, CustomTestStringConvertible {
    var name: String
    var scale: Double

    /// Whether the page has text, whose antialiasing differs more between
    /// OS versions than that of rectangles.
    var hasText: Bool

    var testDescription: String { "\(name)@\(Int(scale))x" }

    var styledTree: URL { ReferenceImage.fixtures.appending(path: "samples/\(name).json") }
    var reference: URL { ReferenceImage.fixtures.appending(path: "samples/\(testDescription).png") }

    /// Raster's tolerances: 8 per channel and 0.1% of pixels for geometry,
    /// 48 per channel and 1% of pixels for text.
    var channelTolerance: Int { hasText ? 48 : 8 }
    var pixelShare: Double { hasText ? 0.01 : 0.001 }
  }

  static let samples = [
    Sample(name: "boxes", scale: 1, hasText: false),
    Sample(name: "headings-and-paragraphs", scale: 1, hasText: true),
    Sample(name: "headings-and-paragraphs", scale: 2, hasText: true),
    Sample(name: "mixed-inline-text", scale: 1, hasText: true),
  ]

  @Test(arguments: samples)
  func matchesItsReferenceImage(sample: Sample) throws {
    let pipeline = PagePipeline(viewport: Size(width: 400, height: 300), scale: sample.scale)
    let png = try pipeline.png(of: .styledTree(sample.styledTree))
    if ReferenceImage.isRecording {
      try png.write(to: sample.reference)
    }
    let actual = try ReferenceImage.bitmap(png: png, scale: sample.scale)
    let expected = try ReferenceImage.bitmap(
      png: Data(contentsOf: sample.reference), scale: sample.scale)
    try #require(actual.width == expected.width && actual.height == expected.height)

    let differing = ReferenceImage.differingPixels(
      actual, expected, channelTolerance: sample.channelTolerance)
    let allowed = Int(Double(actual.width * actual.height) * sample.pixelShare)
    if differing > allowed {
      let failures = ReferenceImage.packages.appending(
        path: "RenderPage/.build/reference-image-failures")
      try FileManager.default.createDirectory(at: failures, withIntermediateDirectories: true)
      try png.write(to: failures.appending(path: "\(sample.testDescription).actual.png"))
    }
    #expect(
      differing <= allowed,
      "\(differing) pixels differ by more than \(sample.channelTolerance); \(allowed) may"
    )
  }
}
