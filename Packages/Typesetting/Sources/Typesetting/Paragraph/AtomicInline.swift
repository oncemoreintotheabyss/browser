/// An object that sits on a line like one character but is not text: a
/// replaced element such as an image, an inline block, or an inline table.
/// CSS calls it an atomic inline-level box.
///
/// Typesetting does not look inside it. It takes the object's width on the
/// line, breaks around it as CSS Text says it breaks around atomic inlines,
/// orders it as a neutral character (U+FFFC OBJECT REPLACEMENT CHARACTER)
/// for the bidirectional algorithm, and reports where it went. Where it
/// goes vertically (`vertical-align`) is Layout's.
public struct AtomicInline: Sendable, Hashable {
  /// The width the object takes on the line: its margin box's width.
  public var width: Double

  /// How far the object reaches above its baseline: from its baseline to
  /// its top margin edge.
  public var ascent: Double

  /// How far the object reaches below its baseline: from its baseline to
  /// its bottom margin edge.
  public var descent: Double

  /// Creates an atomic inline.
  public init(width: Double, ascent: Double, descent: Double) {
    self.width = width
    self.ascent = ascent
    self.descent = descent
  }
}
