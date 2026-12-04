import CoreText
import DisplayList
import Foundation
import Testing
import Typesetting

/// Shaping with the fonts that ship with every macOS and iOS. Advances and
/// glyph identifiers differ between OS versions, so these check structure.
@Suite struct TextShaperTests {
  static func resolved(_ family: String, size: Double = 20, fallbacks: [String] = []) throws
    -> ResolvedFont
  {
    let families = ([family] + fallbacks).map { FontFamily.named($0) }
    return try #require(FontResolver().resolve(FontRequest(families: families, size: size)))
  }

  static func shape(
    _ text: String,
    family: String = "Helvetica",
    size: Double = 20,
    direction: TextDirection = .leftToRight
  ) throws -> [ShapedRun] {
    TextShaper().shape(text, font: try resolved(family, size: size), direction: direction)
  }

  static func postScriptName(of font: Font) -> String? {
    guard case .installed(let postScriptName) = font.source else { return nil }

    return postScriptName
  }

  @Test func emptyTextShapesToNothing() throws {
    #expect(try Self.shape("").isEmpty)
  }

  @Test func aWordIsOneRunWithAGlyphPerLetter() throws {
    let font = try Self.resolved("Helvetica")
    let runs = TextShaper().shape("Hello", font: font, direction: .leftToRight)
    let run = try #require(runs.first)

    #expect(runs.count == 1)
    #expect(run.font == font.font)
    #expect(run.range == 0..<5)
    #expect(run.direction == .leftToRight)
    #expect(run.glyphs.map(\.cluster) == [0, 1, 2, 3, 4])
    #expect(run.glyphs.allSatisfy { $0.identifier != 0 })
    // The two `l`s are the same glyph.
    #expect(run.glyphs[2].identifier == run.glyphs[3].identifier)
  }

  @Test func glyphsAdvanceAlongTheBaseline() throws {
    let run = try #require(try Self.shape("Hello").first)

    #expect(run.glyphs[0].position == .zero)
    #expect(run.glyphs.allSatisfy { $0.position.y == 0 })
    #expect(run.glyphs.allSatisfy { $0.advance > 0 })
    for (glyph, next) in zip(run.glyphs, run.glyphs.dropFirst()) {
      #expect(next.position.x > glyph.position.x)
      #expect(abs(next.position.x - (glyph.position.x + glyph.advance)) < 0.001)
    }
    #expect(abs(run.advance - run.glyphs.map(\.advance).reduce(0, +)) < 0.001)
  }

  @Test func advancesScaleWithFontSize() throws {
    let small = try #require(try Self.shape("Hello", size: 10).first)
    let large = try #require(try Self.shape("Hello", size: 40).first)

    #expect(abs(large.advance - small.advance * 4) < small.advance * 0.02)
  }

  @Test func aSpaceIsAGlyphWithAnAdvance() throws {
    let run = try #require(try Self.shape("a b").first)

    #expect(run.glyphs.count == 3)
    #expect(run.glyphs[1].advance > 0)
  }

  @Test func aCombiningMarkSharesItsBasesCluster() throws {
    let runs = try Self.shape("e\u{301}x")
    let clusters = runs.flatMap(\.glyphs).map(\.cluster)

    #expect(Set(clusters) == [0, 2])
    #expect(clusters == clusters.sorted())
  }

  @Test func clustersAreUTF16Offsets() throws {
    // U+1D11E is two UTF-16 code units, so `b` is at offset 3.
    let runs = try Self.shape("a\u{1D11E}b")
    let clusters = runs.flatMap(\.glyphs).map(\.cluster)

    #expect(clusters == [0, 1, 3])
    #expect(runs.map(\.range).first?.lowerBound == 0)
    #expect(runs.map(\.range).last?.upperBound == 4)
  }

  @Test func ligaturesNeverSplitOrReorderClusters() throws {
    let runs = try Self.shape("office waffle", family: "Times New Roman")
    let clusters = runs.flatMap(\.glyphs).map(\.cluster)

    #expect(clusters.count <= 13)
    #expect(clusters == clusters.sorted())
    #expect(Set(clusters).count == clusters.count)
    #expect(clusters.first == 0)
  }

  @Test func turningLigaturesOffGivesEveryLetterItsOwnGlyph() throws {
    let font = try Self.resolved("Times")
    let off = [FontFeature(tag: "liga", value: 0)]
    let runs = TextShaper().shape("office", font: font, direction: .leftToRight, features: off)

    #expect(runs.flatMap(\.glyphs).count == 6)
  }

  @Test func letterSpacingTurnsOptionalLigaturesOffAndFeaturesTurnThemBackOn() throws {
    // Times draws "ffi" as one ligature on macOS 27.2: six letters, four
    // glyphs.
    let font = FontRequest(families: [.named("Times")], size: 20)
    let spaced = TextSpan(text: "office", font: font, letterSpacing: 1)
    var ligated = spaced
    ligated.fontFeatures = [FontFeature(tag: "liga")]
    let measurer = TextMeasurer()
    let spacedLine = try #require(
      measurer.lines(of: Paragraph(spans: [spaced]), availableWidth: .infinity).only)
    let ligatedLine = try #require(
      measurer.lines(of: Paragraph(spans: [ligated]), availableWidth: .infinity).only)
    let plain = try Self.shape("office", family: "Times")

    #expect(plain.flatMap(\.glyphs).count < 6)
    #expect(spacedLine.runs.flatMap(\.run.glyphs).count == 6)
    #expect(ligatedLine.runs.flatMap(\.run.glyphs).count == plain.flatMap(\.glyphs).count)
  }

  @Test func rightToLeftTextIsDrawnLeftToRightWithClustersGoingDown() throws {
    let runs = try Self.shape("שלום", direction: .rightToLeft)
    let glyphs = runs.flatMap(\.glyphs)

    #expect(runs.allSatisfy { $0.direction == .rightToLeft })
    #expect(glyphs.map(\.cluster) == [3, 2, 1, 0])
    for run in runs {
      for (glyph, next) in zip(run.glyphs, run.glyphs.dropFirst()) {
        #expect(next.position.x > glyph.position.x)
      }
    }
  }

  @Test func directionIsForcedWhateverTheCharacters() throws {
    let forced = try Self.shape("abc", direction: .rightToLeft)
    let natural = try Self.shape("abc")

    #expect(forced.flatMap(\.glyphs).map(\.cluster) == [2, 1, 0])
    #expect(forced.first?.direction == .rightToLeft)
    #expect(abs((forced.first?.advance ?? 0) - (natural.first?.advance ?? 1)) < 0.5)

    let hebrew = try Self.shape("שלום", direction: .leftToRight)
    #expect(hebrew.flatMap(\.glyphs).map(\.cluster) == [0, 1, 2, 3])
  }

  @Test func rightToLeftTextEndingInASpaceStartsAtItsOrigin() throws {
    // CoreText hangs trailing white space outside a right-to-left line, at
    // a negative position; a shaped run starts at its own origin anyway.
    for family in ["Helvetica", "Times"] {
      let runs = try Self.shape("שלום עולם ", family: family, direction: .rightToLeft)
      let ends = runs.reduce(into: [0.0]) { $0.append($0.last! + $1.advance) }

      #expect(runs.first?.range == 9..<10)
      for (run, start) in zip(runs, ends) {
        let first = try #require(run.glyphs.first)
        #expect(abs(first.position.x) < 0.001, "\(family) run \(run.range) starts at \(start)")
      }
    }
  }

  @Test func glyphRunCarriesFontGlyphsAndPositions() throws {
    let run = try #require(try Self.shape("Hi").first)
    let glyphRun = run.glyphRun(origin: Point(x: 10, y: 30), color: .black)

    #expect(glyphRun.font == run.font)
    #expect(glyphRun.origin == Point(x: 10, y: 30))
    #expect(glyphRun.color == .black)
    #expect(glyphRun.glyphs.map(\.identifier) == run.glyphs.map(\.identifier))
    #expect(glyphRun.glyphs.map(\.position) == run.glyphs.map(\.position))
  }

  @Test func shapedGlyphsAreTheOnesTheFontHasForThoseLetters() throws {
    let run = try #require(try Self.shape("Hxk").first)
    let name = try #require(Self.postScriptName(of: run.font))

    // What Raster does to find the font again, and what the display list's
    // own text fixture was made with.
    let font = CTFontCreateWithName(name as CFString, run.font.size, nil)
    let characters = Array("Hxk".utf16)
    var expected = [CGGlyph](repeating: 0, count: characters.count)
    CTFontGetGlyphsForCharacters(font, characters, &expected, characters.count)

    #expect(run.glyphs.map(\.identifier) == expected)
  }
}
