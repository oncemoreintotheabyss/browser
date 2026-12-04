import DisplayList
import Testing

@testable import Typesetting

/// The fixed-width fake: every character one em wide, Ahem's metrics.
@Suite struct FixedWidthShaperTests {
  static let font = FixedWidthFontResolver().resolve(FontRequest(families: [], size: 10))!

  static func shape(_ text: String, direction: TextDirection = .leftToRight) -> [ShapedRun] {
    FixedWidthShaper().shape(text, font: font, direction: direction)
  }

  @Test func resolvesEveryRequestToTheFakeFontAtItsSize() {
    let request = FontRequest(
      families: [.named("Helvetica")], weight: 700, style: .italic, size: 12)
    let resolved = FixedWidthFontResolver().resolve(request)

    #expect(resolved?.font == Font(source: .installed(postScriptName: "FixedWidth"), size: 12))
    #expect(resolved?.weight == 700)
    #expect(resolved?.isSlanted == true)
  }

  @Test func emptyTextShapesToNothing() {
    #expect(Self.shape("").isEmpty)
  }

  @Test func everyCharacterIsOneEmWide() throws {
    let run = try #require(Self.shape("ab c").first)

    #expect(run.advance == 40)
    #expect(run.range == 0..<4)
    #expect(run.font == Self.font.font)
    #expect(run.glyphs.map(\.advance) == [10, 10, 10, 10])
    #expect(run.glyphs.map(\.position) == [0, 10, 20, 30].map { Point(x: $0, y: 0) })
    #expect(run.glyphs.map(\.cluster) == [0, 1, 2, 3])
    #expect(run.glyphs.map(\.identifier) == [0x61, 0x62, 0x20, 0x63])
  }

  @Test func rightToLeftGlyphsAreInDrawingOrder() throws {
    let run = try #require(Self.shape("\u{05D0}\u{05D1}", direction: .rightToLeft).first)

    #expect(run.direction == .rightToLeft)
    #expect(run.glyphs.map(\.cluster) == [1, 0])
    #expect(run.glyphs.map(\.identifier) == [0x05D1, 0x05D0])
    #expect(run.glyphs.map(\.position.x) == [0, 10])
  }

  @Test func aCharacterOfSeveralScalarsIsOneGlyph() throws {
    let run = try #require(Self.shape("e\u{301}\u{1F44D}\u{1F3FD}x").first)

    #expect(run.glyphs.map(\.cluster) == [0, 2, 6])
    #expect(run.advance == 30)
  }

  @Test func invisibleCharactersHaveNoGlyph() throws {
    let run = try #require(Self.shape("a\u{200B}b").first)

    #expect(run.glyphs.map(\.cluster) == [0, 2])
    #expect(run.range == 0..<3)
    #expect(run.advance == 20)
  }

  @Test func metricsAreAhems() {
    let metrics = FixedWidthShaper().metrics(of: Self.font)

    #expect(metrics?.ascent == 8)
    #expect(metrics?.descent == 2)
    #expect(metrics?.lineGap == 0)
    #expect(metrics?.normalLineHeight == 10)
    #expect(metrics?.xHeight == 8)
    #expect(metrics?.capHeight == 8)
  }
}
