/// One thing placed on a line: an item of text, an atomic inline, or an
/// empty place that holds an inline box's edges where the box has nothing
/// else on the line (an empty box, or one whose only text on the line
/// hangs).
struct LinePiece {
  /// The item, or nil for an empty place.
  var item: TextItem?

  /// Where the piece is in the text, in scalars: what orders pieces before
  /// bidi reordering.
  var position: Int

  /// The span the piece is from; for an empty piece, its box's first span.
  /// It orders pieces at the same position, such as two empty boxes side
  /// by side.
  var spanIndex: Int

  /// The embedding level, which bidi reordering orders pieces by.
  var level: UInt8

  /// The inline boxes the piece is in.
  var boxes: Set<Int>

  /// Whether the piece comes before another in the text. At one position
  /// an empty piece comes before an item from the same span: a box starts
  /// before its first character.
  func precedes(_ other: LinePiece) -> Bool {
    (position, spanIndex, item == nil ? 0 : 1)
      < (other.position, other.spanIndex, other.item == nil ? 0 : 1)
  }
}
