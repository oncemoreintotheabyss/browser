import DisplayList
import Paint
import StyleOutput
import Typesetting

/// Shapes text the way Typesetting's `FixedWidthTextMeasurer` measures it,
/// which is how Layout's fixtures were laid out: every character one em
/// wide, in a font named `FixedWidth` that nothing draws. A glyph's
/// identifier is its character's code point, cut to 16 bits, so a fixture
/// shows which text was drawn.
///
/// Right-to-left text comes out in visual order, the last character
/// leftmost, as a real shaper draws it. Caret positions are looked up by
/// code point, so they are for text without surrogate pairs.
struct FakeGlyphRunShaper: GlyphRunShaping {
  func glyphRuns(
    of text: String, style: ComputedStyle, color: Color, at placement: TextPlacement
  ) -> [GlyphRun] {
    let isRightToLeft = placement.direction == .rightToLeft
    let size = style.fontSize
    let scalars = Array(text.unicodeScalars)
    let visual = isRightToLeft ? scalars.reversed() : scalars
    // The edge at the visual left of a character is the caret after it in
    // right-to-left text.
    let lefts = placement.caretPositions.map { isRightToLeft ? $0.dropFirst().reversed() : $0 }
    let visible = placement.visibleCharacters ?? scalars.indices
    let glyphs = visual.enumerated().compactMap { index, scalar -> Glyph? in
      guard visible.contains(isRightToLeft ? scalars.count - 1 - index : index) else { return nil }
      return Glyph(
        identifier: UInt16(truncatingIfNeeded: scalar.value),
        position: Point(x: lefts?[index] ?? Double(index) * size, y: 0)
      )
    }
    let font = Font(source: .installed(postScriptName: "FixedWidth"), size: size)
    return [GlyphRun(font: font, origin: placement.origin, glyphs: glyphs, color: color)]
  }
}
