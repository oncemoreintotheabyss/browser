import CoreGraphics
import CoreText
import DisplayList

/// Text.
extension Painter {
  /// Fills the glyphs of a run. A run whose font cannot be found draws
  /// nothing: its glyph identifiers mean nothing in any other font.
  func draw(_ glyphRun: GlyphRun) {
    guard !glyphRun.glyphs.isEmpty, let font = resolve(glyphRun.font) else { return }

    let glyphs = glyphRun.glyphs.map(\.identifier)
    // The text matrix below turns glyphs the right way up in a context
    // whose `y` grows downward. Positions pass through it too, so they are
    // given with `y` negated.
    let positions = glyphRun.glyphs.map { glyph in
      CGPoint(
        x: glyphRun.origin.x + glyph.position.x,
        y: -(glyphRun.origin.y + glyph.position.y)
      )
    }

    context.saveGState()
    context.setFillColor(glyphRun.color.coreGraphicsColor)
    context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
    CTFontDrawGlyphs(font, glyphs, positions, glyphs.count, context)
    context.restoreGState()
  }

  /// The CoreText font for a display list font, remembered for the rest of
  /// the render.
  private func resolve(_ font: Font) -> CTFont? {
    if let known = resolvedFonts[font] {
      return known
    }
    let resolved = FontResolver(fontData: resources.fonts).resolve(font)
    resolvedFonts[font] = resolved
    return resolved
  }
}
