import DisplayList
import StyleOutput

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
}
