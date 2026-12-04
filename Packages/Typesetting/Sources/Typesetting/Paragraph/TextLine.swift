/// One line of a paragraph that has been broken for a width.
public struct TextLine: Sendable, Hashable {
  /// The UTF-16 range of the paragraph's text on this line, including the
  /// white space that hangs at its end and the line feed that ended it.
  /// The lines' ranges tile the paragraph's text in order.
  public var range: Range<Int>

  /// The line's glyph runs in drawing order, left to right. Hanging white
  /// space and the line feed are not in them.
  public var runs: [LineRun]

  /// The width of the line's content: the sum of its runs' advances and
  /// its atomic inlines' widths. Hanging white space is not counted.
  public var width: Double

  /// The width of the white space that hangs at the end of the line. Zero
  /// when nothing hangs.
  public var trailingWhitespaceWidth: Double

  /// The greatest ascent among the fonts of the spans on the line: each
  /// span's first available font, not its fallback fonts.
  public var ascent: Double

  /// The greatest descent among the fonts of the spans on the line.
  public var descent: Double

  /// The greatest line gap among the fonts of the spans on the line.
  public var lineGap: Double

  /// Whether the line ended at a line feed or other forced break, and not
  /// because it was full or the paragraph ended.
  public var endsWithForcedBreak: Bool

  /// The atomic inlines on the line, left to right. Their widths are in
  /// ``width``; their ascents and descents are not in ``ascent`` and
  /// ``descent``, which are only the fonts'.
  public var atomicInlines: [LineAtomicInline]

  /// Creates a line.
  public init(
    range: Range<Int>,
    runs: [LineRun],
    width: Double,
    trailingWhitespaceWidth: Double,
    ascent: Double,
    descent: Double,
    lineGap: Double,
    endsWithForcedBreak: Bool,
    atomicInlines: [LineAtomicInline] = []
  ) {
    self.range = range
    self.runs = runs
    self.width = width
    self.trailingWhitespaceWidth = trailingWhitespaceWidth
    self.ascent = ascent
    self.descent = descent
    self.lineGap = lineGap
    self.endsWithForcedBreak = endsWithForcedBreak
    self.atomicInlines = atomicInlines
  }
}
