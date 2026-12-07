import CoreText
import DisplayList
import Raster
import Testing

/// The system UI font, which has no public name, drawn by its source.
@Suite struct SystemUIFontTests {
  /// The glyphs of "Hamburg" in the system font, from CoreText.
  private func glyphs(italic: Bool) -> [Glyph] {
    let font = CTFontCreateUIFontForLanguage(.system, 40, nil)!
    let characters = Array("Hamburg".utf16)
    var identifiers = [CGGlyph](repeating: 0, count: characters.count)
    CTFontGetGlyphsForCharacters(font, characters, &identifiers, characters.count)
    return identifiers.enumerated().map { index, identifier in
      Glyph(identifier: identifier, position: Point(x: Double(index) * 26, y: 0))
    }
  }

  private func inkCount(weight: Double, italic: Bool = false) throws -> Int {
    let font = Font(
      source: .systemUI(isItalic: italic), size: 40,
      variations: [FontVariation(axis: 0x7767_6874, value: weight)])
    let run = GlyphRun(
      font: font, origin: Point(x: 4, y: 44), glyphs: glyphs(italic: italic), color: .black)
    let bitmap = try render([.drawGlyphRun(glyphRun: run)], width: 200, height: 60)
    return bitmap.width * bitmap.height - bitmap.count(of: .clear)
  }

  @Test func drawsTheSystemFont() throws {
    #expect(try inkCount(weight: 400) > 500)
  }

  @Test func heavierWeightsDrawMoreInk() throws {
    #expect(try inkCount(weight: 700) > inkCount(weight: 400))
  }

  @Test func italicDraws() throws {
    #expect(try inkCount(weight: 400, italic: true) > 500)
  }
}
