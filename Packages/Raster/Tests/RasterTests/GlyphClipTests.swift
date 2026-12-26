import DisplayList
import Raster
import Testing

/// Clipping to glyph outlines: text is not exact between machines, so these check where paint
/// lands, not pixel values.
@Suite struct GlyphClipTests {
  let everything = Command.fill(left: -100, top: -100, width: 200, height: 200, color: .red)

  @Test func paintsOnlyInsideTheGlyphs() throws {
    let run = GlyphRunTests.run(font: GlyphRunTests.helvetica)

    let bitmap = try render(
      [.pushGlyphClip(glyphRuns: [run]), everything, .popClip], width: 40, height: 40)

    // The fill takes the glyphs' shape: ink above the baseline at y = 30 only, and far less
    // than the whole surface.
    let rows = GlyphRunTests.inkedRows(of: bitmap)
    #expect(rows.first == 12 || rows.first == 13)
    #expect(rows.last == 29)
    #expect(bitmap.count(of: .red) > 50)
    #expect(bitmap.count(of: .red) < 400)
  }

  @Test func drawsAfterThePopUnclipped() throws {
    let run = GlyphRunTests.run(font: GlyphRunTests.helvetica)

    let bitmap = try render(
      [
        .pushGlyphClip(glyphRuns: [run]), .popClip,
        .fill(left: 0, top: 0, width: 1, height: 1, color: .blue),
      ],
      width: 40, height: 40)

    #expect(bitmap.pixel(column: 0, row: 0) == .blue)
  }

  @Test func clipsEverythingAwayWhenNoFontResolves() throws {
    let font = Font(source: .installed(postScriptName: "NoSuchFont-Regular"), size: 24)
    let run = GlyphRunTests.run(font: font)

    let bitmap = try render(
      [.pushGlyphClip(glyphRuns: [run]), everything, .popClip], width: 40, height: 40)

    #expect(bitmap.count(of: .clear) == 1600)
  }
}
