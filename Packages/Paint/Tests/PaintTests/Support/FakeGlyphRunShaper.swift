import DisplayList
import Paint
import StyleOutput

/// Shapes text the way Typesetting's `FixedWidthTextMeasurer` measures it,
/// which is how Layout's fixtures were laid out: every character one em
/// wide, in a font named `FixedWidth` that nothing draws. A glyph's
/// identifier is its character's code point, cut to 16 bits, so a fixture
/// shows which text was drawn.
struct FakeGlyphRunShaper: GlyphRunShaping {
  func glyphRuns(of text: String, style: ComputedStyle, origin: Point, color: Color) -> [GlyphRun] {
    let size = style.fontSize
    let glyphs = text.unicodeScalars.enumerated().map { index, scalar in
      Glyph(
        identifier: UInt16(truncatingIfNeeded: scalar.value),
        position: Point(x: Double(index) * size, y: 0)
      )
    }
    let font = Font(source: .installed(postScriptName: "FixedWidth"), size: size)
    return [GlyphRun(font: font, origin: origin, glyphs: glyphs, color: color)]
  }
}
