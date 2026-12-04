import CoreText
import DisplayList
import Foundation
import Raster
import Testing

/// Text is not exact between machines, so these tests check where ink
/// lands and how fonts are found, not pixel values. `ReferenceImageTests`
/// covers what text looks like.
@Suite struct GlyphRunTests {
  /// "Hi" in Helvetica: glyph identifiers from `text-lines.json`'s font.
  static func run(font: Font, color: Color = .black) -> GlyphRun {
    GlyphRun(
      font: font,
      origin: Point(x: 4, y: 30),
      glyphs: [
        Glyph(identifier: 43, position: .zero),
        Glyph(identifier: 76, position: Point(x: 17.33, y: 0)),
      ],
      color: color
    )
  }

  static let helvetica = Font(source: .installed(postScriptName: "Helvetica"), size: 24)

  /// The rows that have any ink in them.
  static func inkedRows(of bitmap: Bitmap) -> [Int] {
    (0..<bitmap.height).filter { row in
      (0..<bitmap.width).contains { bitmap.pixel(column: $0, row: row).alpha > 0 }
    }
  }

  @Test func drawsGlyphsAboveTheBaseline() throws {
    let bitmap = try render(
      [.drawGlyphRun(glyphRun: Self.run(font: Self.helvetica))], width: 40, height: 40)

    // Neither glyph has a descender: the ink is the cap height above the
    // baseline at y = 30 and nothing is below it.
    let rows = Self.inkedRows(of: bitmap)
    #expect(rows.first == 12 || rows.first == 13)
    #expect(rows.last == 29)
  }

  @Test func fillsGlyphsWithTheRunColor() throws {
    let run = Self.run(font: Self.helvetica, color: .red)

    let bitmap = try render([.drawGlyphRun(glyphRun: run)], width: 40, height: 40)

    #expect(bitmap.count(of: .red) > 50)
    #expect(bitmap.count(of: .black) == 0)
  }

  @Test func skipsRunWhoseInstalledFontIsUnknown() throws {
    let font = Font(source: .installed(postScriptName: "NoSuchFont-Regular"), size: 24)

    let bitmap = try render([.drawGlyphRun(glyphRun: Self.run(font: font))], width: 40, height: 40)

    #expect(bitmap.count(of: .clear) == 1600)
  }

  @Test func skipsRunWhoseLoadedFontWasNotGiven() throws {
    let font = Font(source: .loaded(identifier: FontIdentifier(rawValue: 404)), size: 24)

    let bitmap = try render([.drawGlyphRun(glyphRun: Self.run(font: font))], width: 40, height: 40)

    #expect(bitmap.count(of: .clear) == 1600)
  }

  /// A font given as data draws the same as the installed font the data
  /// came from.
  @Test func drawsWithFontLoadedFromData() throws {
    let installed = Font(source: .installed(postScriptName: "Geneva"), size: 24)
    let identifier = FontIdentifier(rawValue: 1)
    let loaded = Font(source: .loaded(identifier: identifier), size: 24)
    let resources = RasterResources(fonts: [identifier: try Self.fileData(postScriptName: "Geneva")]
    )

    let expected = try render(
      [.drawGlyphRun(glyphRun: Self.run(font: installed))], width: 40, height: 40)
    let actual = try render(
      [.drawGlyphRun(glyphRun: Self.run(font: loaded))],
      width: 40,
      height: 40,
      resources: resources
    )

    #expect(expected.count(of: .clear) < 1600)
    #expect(actual == expected)
  }

  /// The bytes of the file an installed font comes from.
  static func fileData(postScriptName: String) throws -> Data {
    let font = CTFontCreateWithName(postScriptName as CFString, 12, nil)
    let location = try #require(CTFontCopyAttribute(font, kCTFontURLAttribute) as? URL)
    return try Data(contentsOf: location)
  }
}
