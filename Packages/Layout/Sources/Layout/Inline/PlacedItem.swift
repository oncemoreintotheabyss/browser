import StyleOutput

/// Something on a line with its horizontal position worked out, relative to
/// the start of the line, before text alignment.
indirect enum PlacedItem: Sendable {
  case text(PlacedText)
  case inline(PlacedInline)

  /// An atomic inline: its index, and where its left margin edge is.
  case atomic(index: Int, left: Double)

  /// The static position of an absolutely positioned box: where on the
  /// line it would have started.
  case absolute(node: StyledNodeID, left: Double)

  /// Where the item starts.
  var left: Double {
    switch self {
    case .absolute(_, let left), .atomic(_, let left): left
    case .inline(let piece): piece.left
    case .text(let text): text.left
    }
  }
}

struct PlacedText: Sendable {
  var node: StyledNodeID
  var style: ComputedStyle
  var text: String
  var left: Double
  var width: Double

  /// The paragraph's text it holds.
  var range: Range<Int>

  /// Its embedding level from the bidirectional algorithm.
  var level: UInt8 = 0

  /// For each UTF-16 offset in `text`, its end included, where the caret
  /// before it goes, from `left`.
  var caretPositions: [Double]
}

/// One piece of an inline box: the part of it on one line.
struct PlacedInline: Sendable {
  var boxIndex: Int

  /// The left edge of the piece's border box.
  var left: Double

  /// The width of the piece's border box.
  var width = 0.0

  /// Whether this piece has the box's left edge, and its right edge
  /// ([CSS 2, section 9.4.2](https://drafts.csswg.org/css2/#inline-formatting):
  /// "When an inline box is split, margins, borders, and padding have no
  /// visual effect where the split occurs").
  var hasLeftEdge: Bool
  var hasRightEdge = false

  var children: [PlacedItem] = []
}
