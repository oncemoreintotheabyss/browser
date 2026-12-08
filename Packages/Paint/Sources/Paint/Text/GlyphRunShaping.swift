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
}
