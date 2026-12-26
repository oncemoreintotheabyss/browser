import CoreGraphics
import CoreText
import DisplayList
import Foundation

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
    if glyphRun.font.syntheticOblique {
      slant(about: glyphRun.origin.y)
    }
    if glyphRun.font.syntheticBold {
      embolden(size: glyphRun.font.size, color: glyphRun.color)
    }
    CTFontDrawGlyphs(font, glyphs, positions, glyphs.count, context)
    context.restoreGState()
  }

  /// The slant of a synthesized oblique: CSS's default oblique angle,
  /// 14 degrees (CSS Fonts 4, section 2.4), leaning the glyphs right about
  /// their baseline.
  static let syntheticObliqueAngle = 14.0

  /// The width of the outline a synthesized bold adds, as a share of the
  /// font size: the glyphs are filled and stroked in their color, which
  /// thickens each stroke by this width.
  static let syntheticBoldStrokeShare = 1.0 / 24

  /// Shears what follows so that points above `baseline` move right in
  /// proportion to their height, and the baseline stays put.
  private func slant(about baseline: Double) {
    context.concatenate(Self.slant(about: baseline))
  }

  /// The shear of a synthesized oblique about a baseline.
  static func slant(about baseline: Double) -> CGAffineTransform {
    let shear = tan(Self.syntheticObliqueAngle * .pi / 180)
    return CGAffineTransform(a: 1, b: 0, c: -shear, d: 1, tx: shear * baseline, ty: 0)
  }

  private func embolden(size: Double, color: Color) {
    context.setTextDrawingMode(.fillStroke)
    context.setStrokeColor(color.coreGraphicsColor)
    context.setLineWidth(size * Self.syntheticBoldStrokeShare)
    context.setLineJoin(.round)
  }

  /// The CoreText font for a display list font, remembered for the rest of
  /// the render.
  func resolve(_ font: Font) -> CTFont? {
    if let known = resolvedFonts[font] {
      return known
    }
    let resolved = FontResolver(fontData: resources.fonts).resolve(font)
    resolvedFonts[font] = resolved
    return resolved
  }
}
