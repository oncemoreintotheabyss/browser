import DisplayList

/// One glyph of a ``ShapedRun``: which glyph, where it goes, how far it
/// moves the pen, and which part of the text it came from.
public struct ShapedGlyph: Sendable, Hashable {
  /// The glyph's index in the run's font: CoreGraphics' `CGGlyph`.
  public var identifier: UInt16

  /// The glyph's origin on the baseline, relative to the run's origin, in
  /// CSS pixels with `y` growing downward. This is exactly a display list
  /// ``DisplayList/Glyph/position``.
  public var position: Point

  /// How far the glyph moves the pen along the line. Zero for a mark that
  /// sits on another glyph.
  public var advance: Double

  /// The UTF-16 offset, in the string that was shaped, of the first code
  /// unit of the cluster this glyph belongs to. A cluster is the smallest
  /// piece of text whose glyphs cannot be told apart: a letter with its
  /// combining marks, the letters of a ligature, an emoji sequence. Every
  /// glyph of one cluster has the same value.
  public var cluster: Int

  /// Creates a shaped glyph.
  public init(identifier: UInt16, position: Point, advance: Double, cluster: Int) {
    self.identifier = identifier
    self.position = position
    self.advance = advance
    self.cluster = cluster
  }
}
