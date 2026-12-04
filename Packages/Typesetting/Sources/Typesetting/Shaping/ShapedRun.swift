import DisplayList

/// Glyphs of one font that read in one direction, positioned relative to
/// the run's own origin on the baseline.
///
/// A run is the shaped form of a contiguous piece of text. It converts to a
/// display list ``DisplayList/GlyphRun`` with ``glyphRun(origin:color:)``,
/// losing only what drawing does not need: advances and clusters.
public struct ShapedRun: Sendable, Hashable {
  /// The font every glyph in the run belongs to. When the font that was
  /// asked for has no glyph for some of the text, this is the fallback font
  /// that does.
  public var font: Font

  /// The glyphs in drawing order, left to right. In a right-to-left run
  /// their ``ShapedGlyph/cluster`` values therefore go down.
  public var glyphs: [ShapedGlyph]

  /// The UTF-16 range, in the string that was shaped, that the run covers.
  public var range: Range<Int>

  /// The direction the run's text reads in.
  public var direction: TextDirection

  /// The width of the run: how far it moves the pen along the line. The
  /// next run's origin is this far to the right of this run's.
  public var advance: Double

  /// Creates a shaped run.
  public init(
    font: Font,
    glyphs: [ShapedGlyph],
    range: Range<Int>,
    direction: TextDirection,
    advance: Double
  ) {
    self.font = font
    self.glyphs = glyphs
    self.range = range
    self.direction = direction
    self.advance = advance
  }

  /// The run as a display list command's payload: the same font, glyph
  /// identifiers, and positions, placed at an origin and given a color.
  public func glyphRun(origin: Point, color: Color) -> GlyphRun {
    let drawnGlyphs = glyphs.map { Glyph(identifier: $0.identifier, position: $0.position) }
    return GlyphRun(font: font, origin: origin, glyphs: drawnGlyphs, color: color)
  }
}
