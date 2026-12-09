import DisplayList
import Foundation
import Raster
import RenderPage
import StyleOutput
import Testing

// Serialized until #617: too many font queries in flight at once hang the
// system's font daemon.

/// The sample pages through every stage, from their HTML and from their
/// styled trees, compared with their reference images.
@Suite(.serialized) struct SampleTests {
  struct Sample: Sendable, CustomTestStringConvertible {
    var name: String
    var scale: Double

    /// Whether the page has text, whose antialiasing differs more between
    /// OS versions than that of rectangles.
    var hasText: Bool

    var testDescription: String { "\(name)@\(Int(scale))x" }

    var html: URL { ReferenceImage.fixtures.appending(path: "samples/\(name).html") }
    var styledTree: URL { ReferenceImage.fixtures.appending(path: "samples/\(name).json") }
    var reference: URL { ReferenceImage.fixtures.appending(path: "samples/\(testDescription).png") }

    /// Raster's tolerances: 8 per channel and 0.1% of pixels for geometry,
    /// 48 per channel and 1% of pixels for text.
    var channelTolerance: Int { hasText ? 48 : 8 }
    var pixelShare: Double { hasText ? 0.01 : 0.001 }

    var pipeline: PagePipeline {
      PagePipeline(viewport: Size(width: 400, height: 300), scale: scale)
    }
  }

  static let samples = [
    Sample(name: "boxes", scale: 1, hasText: false),
    Sample(name: "headings-and-paragraphs", scale: 1, hasText: true),
    Sample(name: "headings-and-paragraphs", scale: 2, hasText: true),
    Sample(name: "mixed-inline-text", scale: 1, hasText: true),
  ]

  /// The styled tree is what a browser's cascade gives the page, so this is
  /// the picture the reference images record.
  @Test(arguments: samples)
  func styledTreeMatchesItsReferenceImage(sample: Sample) async throws {
    let png = try await sample.pipeline.png(of: .styledTree(sample.styledTree))
    if ReferenceImage.isRecording {
      try png.write(to: sample.reference)
    }
    try expectMatch(png, sample: sample, path: "styled-tree")
  }

  @Test(arguments: samples)
  func htmlMatchesItsReferenceImage(sample: Sample) async throws {
    let png = try await sample.pipeline.png(of: .html(sample.html))
    try expectMatch(png, sample: sample, path: "html")
  }

  /// Images are read from files beside the HTML, so this page is drawn from
  /// its HTML only; a styled tree names images by number and carries none.
  @Test(arguments: [1.0, 2.0])
  func imagesMatchTheirReferenceImage(scale: Double) async throws {
    let sample = Sample(name: "images", scale: scale, hasText: true)
    let png = try await sample.pipeline.png(of: .html(sample.html))
    if ReferenceImage.isRecording {
      try png.write(to: sample.reference)
    }
    try expectMatch(png, sample: sample, path: "html")
  }

  @Test func imagesAreReadOnceAndNumberedInTreeOrder() async throws {
    let sample = Sample(name: "images", scale: 1, hasText: true)
    let page = try await sample.pipeline.styledPage(ofHTMLFile: sample.html)
    let replaced = (0..<page.tree.count).map(StyledNodeID.init(index:))
      .compactMap { page.tree.replacedContent(of: $0) }
    let colors = ReplacedContent(
      image: 1, naturalWidth: 4, naturalHeight: 2, pixelWidth: 4, pixelHeight: 2)

    #expect(replaced == [colors, colors, colors, ReplacedContent()])
    #expect(page.images.count == 1)
    #expect(page.images[ImageIdentifier(rawValue: 1)]?.width == 4)
  }

  /// Style's output for each page is its styled tree, except where Style
  /// still differs from browsers (see the package's Decisions).
  @Test(arguments: ["boxes", "headings-and-paragraphs"])
  func styleGivesTheSampleStyledTree(name: String) async throws {
    let sample = Sample(name: name, scale: 1, hasText: true)
    let expected = try JSONDecoder().decode(
      StyledTree.self, from: Data(contentsOf: sample.styledTree))
    #expect(try await sample.pipeline.styledTree(ofHTMLFile: sample.html) == expected)
  }

  @Test func styleGivesMixedInlineTextItsStyledTree() async throws {
    let sample = Sample(name: "mixed-inline-text", scale: 1, hasText: true)
    let expected = try JSONDecoder().decode(
      StyledTree.self, from: Data(contentsOf: sample.styledTree))
    let styled = try await sample.pipeline.styledTree(ofHTMLFile: sample.html)
    withKnownIssue("Style has no 13 pixel default for monospace text") {
      #expect(styled == expected)
    }
  }

  private func expectMatch(_ png: Data, sample: Sample, path: String) throws {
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
      try png.write(to: failures.appending(path: "\(sample.testDescription).\(path).actual.png"))
    }
    #expect(
      differing <= allowed,
      "\(differing) pixels differ by more than \(sample.channelTolerance); \(allowed) may"
    )
  }
}
