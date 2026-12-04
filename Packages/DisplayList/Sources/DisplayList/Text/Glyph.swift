/// One glyph of a ``GlyphRun`` and where it goes.
public struct Glyph: Sendable, Hashable, Codable {
  /// The glyph's index in its font: CoreGraphics' `CGGlyph`.
  public var identifier: UInt16

  /// The glyph's origin on the baseline, relative to the run's
  /// ``GlyphRun/origin``, in CSS pixels with `y` growing downward.
  public var position: Point

  /// Creates a positioned glyph.
  public init(identifier: UInt16, position: Point) {
    self.identifier = identifier
    self.position = position
  }
}
