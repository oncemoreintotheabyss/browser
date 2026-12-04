/// The part of an inline box on one line that is drawn as one piece: what
/// Layout draws a background and borders for.
///
/// A box has one fragment on each line it is on, or more than one when
/// bidi reordering splits its content apart on the line. CSS Writing Modes
/// 3 §2.4.5: "The start-most fragment on the first line box in which the
/// box appears has the start edge's margin, border, and padding; and the
/// end-most fragment on the last line box in which the box appears has the
/// end edge's margin, border, and padding." For a left-to-right box the
/// start-most fragment is the left-most; for a right-to-left box, the
/// right-most.
public struct InlineBoxFragment: Sendable, Hashable {
  /// The index of the box in ``Paragraph/inlineBoxes``.
  public var boxIndex: Int

  /// How far the fragment's left side is from the left edge of the line's
  /// content. When ``includesLeftEdge``, that is the box's left margin
  /// edge; otherwise it is where its content starts.
  public var offset: Double

  /// The fragment's width, including whichever edges it has.
  public var width: Double

  /// Whether the fragment has the margin, border, and padding of the box's
  /// left side.
  public var includesLeftEdge: Bool

  /// Whether the fragment has the margin, border, and padding of the box's
  /// right side.
  public var includesRightEdge: Bool

  /// Creates a fragment.
  public init(
    boxIndex: Int,
    offset: Double,
    width: Double,
    includesLeftEdge: Bool,
    includesRightEdge: Bool
  ) {
    self.boxIndex = boxIndex
    self.offset = offset
    self.width = width
    self.includesLeftEdge = includesLeftEdge
    self.includesRightEdge = includesRightEdge
  }
}
