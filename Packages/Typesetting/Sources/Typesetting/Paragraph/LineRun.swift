/// A shaped run placed on a line.
public struct LineRun: Sendable, Hashable {
  /// The glyphs. Its range and clusters are UTF-16 offsets into the
  /// paragraph's text.
  public var run: ShapedRun

  /// How far the run's origin is from the left edge of the line's content,
  /// along the baseline. A display list glyph run for this run has its
  /// origin at the line's left edge plus this, on the line's baseline.
  public var offset: Double

  /// The index, in ``Paragraph/spans``, of the span the run's text is
  /// from. A run never crosses from one span into the next.
  public var spanIndex: Int

  /// The run's embedding level from the Unicode Bidirectional Algorithm.
  /// Even is left-to-right, odd is right-to-left.
  public var bidiLevel: UInt8

  /// Creates a placed run.
  public init(run: ShapedRun, offset: Double, spanIndex: Int, bidiLevel: UInt8) {
    self.run = run
    self.offset = offset
    self.spanIndex = spanIndex
    self.bidiLevel = bidiLevel
  }
}
