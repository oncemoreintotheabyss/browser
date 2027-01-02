/// What `text-overflow` hides of a line whose content overflows it, and what
/// it shows instead.
///
/// The line's children are where they would be without it, hidden parts and
/// all: "Ellipsing only affects rendering and must not affect layout nor
/// dispatching of pointer events"
/// ([CSS Overflow 4, section 4.1](https://drafts.csswg.org/css-overflow-4/#text-overflow)).
public struct LineTruncation: Sendable, Hashable, Codable {
  /// Where the visible part of the line starts, from the line box's left
  /// edge, or nil when nothing is hidden on the left.
  public var left: Double?

  /// Where the visible part ends, or nil when nothing is hidden on the
  /// right.
  public var right: Double?

  /// The ellipses or strings beside the visible part, relative to the line
  /// box. Their `node` is the block container that has the `text-overflow`,
  /// whose style they have.
  public var marks: [TextFragment]

  /// Creates a truncation.
  public init(left: Double? = nil, right: Double? = nil, marks: [TextFragment] = []) {
    self.left = left
    self.right = right
    self.marks = marks
  }
}
