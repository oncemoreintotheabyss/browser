/// Shaped text: glyphs of one font in one color, already positioned.
///
/// Shaping, line breaking, and bidirectional reordering have all happened
/// by the time a run exists; the consumer only fills outlines. Glyph
/// positions are relative to ``origin`` so that a shaped run can be placed,
/// or placed again somewhere else, by changing one point.
public struct GlyphRun: Sendable, Hashable, Codable {
  /// The font every glyph in the run is drawn with.
  public var font: Font

  /// The point on the baseline that glyph positions are relative to.
  public var origin: Point

  /// The glyphs, in drawing order.
  public var glyphs: [Glyph]

  /// The color the glyphs are filled with.
  public var color: Color

  /// Creates a glyph run.
  public init(font: Font, origin: Point, glyphs: [Glyph], color: Color) {
    self.font = font
    self.origin = origin
    self.glyphs = glyphs
    self.color = color
  }
}
