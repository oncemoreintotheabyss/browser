import DisplayList
import StyleOutput
import Typesetting

/// Turns a run of text into glyph runs: what Paint asks of fonts.
///
/// Layout hands Paint text, not glyphs (see "Draw a text fragment by
/// shaping `text`" in Layout's `AGENT.md`), so Paint shapes each text
/// fragment again in its style's font. ``SystemGlyphRunShaper`` does that
/// with the system's fonts through Typesetting; tests use a fake whose
/// output does not depend on which fonts a machine has.
public protocol GlyphRunShaping: Sendable {
  /// Glyph runs that draw `text` in the font of `style`, left to right, the
  /// first with its origin at `origin` on the baseline and each next one
  /// where the one before ends.
  func glyphRuns(of text: String, style: ComputedStyle, origin: Point, color: Color) -> [GlyphRun]

  /// The same for text that reads in `direction`: right-to-left text is
  /// shaped right to left (its glyphs in visual order, as joining scripts
  /// and mirrored characters need), and the runs still come left to right.
  func glyphRuns(
    of text: String,
    style: ComputedStyle,
    origin: Point,
    color: Color,
    direction: TextDirection
  ) -> [GlyphRun]

  /// The metrics of the first available font of `style`, which place and
  /// size text decorations.
  func fontMetrics(of style: ComputedStyle) -> FontMetrics
}

extension GlyphRunShaping {
  /// A shaper that knows only one direction shapes every run left to
  /// right.
  public func glyphRuns(
    of text: String,
    style: ComputedStyle,
    origin: Point,
    color: Color,
    direction: TextDirection
  ) -> [GlyphRun] {
    glyphRuns(of: text, style: style, origin: origin, color: color)
  }

  /// The metrics of the Ahem test font at `style`'s size, for shapers that
  /// know no real font: ascent 0.8em, descent 0.2em, x-height 0.8em, an
  /// underline 0.1em below the baseline and 1/16em thick.
  public func fontMetrics(of style: ComputedStyle) -> FontMetrics {
    let size = style.fontSize
    return FontMetrics(
      ascent: size * 0.8,
      descent: size * 0.2,
      lineGap: 0,
      xHeight: size * 0.8,
      capHeight: size * 0.8,
      underlinePosition: size * 0.1,
      underlineThickness: size / 16,
      unitsPerEm: 1000
    )
  }
}
