import DisplayList
import StyleOutput

/// What kind of box a ``BoxFragment`` is a piece of. Paint needs this to
/// order its work: the backgrounds of blocks are drawn before any inline
/// content, and an atomic inline is drawn whole, in its place in the line.
///
/// [CSS 2, appendix E.2](https://drafts.csswg.org/css2/#painting-order)
public enum BoxFragmentKind: String, Sendable, Hashable, Codable {
  /// An inline-level box that is laid out as a block inside
  /// (`display: inline-block`) and sits in a line as one unbreakable piece.
  case atomicInline

  /// A block-level box: a block container in its parent's block flow.
  case block

  /// One piece of an inline box (a `<span>`, an `<em>`). An inline box that
  /// is broken across lines, or around a block, has one fragment per piece.
  case inline
}

/// The geometry of one box, or of one piece of a box that was broken.
///
/// `borderBox` is in CSS pixels, relative to the top-left corner of the
/// parent fragment's own rectangle. A subtree therefore does not change when
/// only its position does.
public struct BoxFragment: Sendable, Hashable, Codable {
  /// What kind of box this is a piece of.
  public var kind: BoxFragmentKind

  /// The styled node the box was generated for, whose computed style says
  /// how to paint it. Nil for an anonymous box, which has no background, no
  /// border, and nothing else to paint but its children.
  public var node: StyledNodeID?

  /// The border box: the rectangle that the border's outer edge follows.
  public var borderBox: Rectangle

  /// The used margins. They are outside `borderBox` and are here for
  /// inspection; nothing is painted in them.
  public var margin: EdgeSizes

  /// The used border widths. A side where an inline box was broken has
  /// width 0 and no border is painted there.
  public var border: EdgeSizes

  /// The used padding.
  public var padding: EdgeSizes

  /// The fragments inside this one, in the order the box tree has them.
  public var children: [Fragment]

  /// A table with captions has them inside `borderBox`, which is then its
  /// wrapper box, around the box that its border, padding, and background
  /// belong to: this one, relative to the top-left corner of `borderBox`. Nil
  /// for every other box, whose border is at the edge of `borderBox`.
  ///
  /// [CSS Tables 3, section 2.1.1](https://drafts.csswg.org/css-tables-3/#table-wrapper-box)
  public var tableGrid: Rectangle?

  /// For a table whose borders collapse, the borders to paint over its cells'
  /// backgrounds, in order. `border` is then half of them, the room they take
  /// inside this box, and is not painted; nor is it in the cells, where this
  /// is empty. Nil for a box that paints its own border.
  public var collapsedBorders: [CollapsedBorderPiece]?

  /// For a table cell, the column group and the column it starts in, in that
  /// order: their backgrounds go under those of its rows and its own. Nil
  /// when its table has no boxes for columns.
  public var tableColumns: [TableColumnArea]?

  /// True for an empty table cell that `empty-cells: hide` hides: "no borders
  /// or backgrounds are drawn around/behind empty cells", its rows' and
  /// columns' included. Nil for every other box.
  ///
  /// [CSS Tables 3, section 5.2](https://drafts.csswg.org/css-tables-3/#empty-cell-rendering)
  public var isHiddenEmptyCell: Bool?

  /// True for a box after the clamp point of a line-clamp container: see
  /// ``Fragment/isSuppressed``. Nil for every other box, those inside a
  /// suppressed one included.
  public var isSuppressed: Bool?

  /// A table's baseline, its first row's, down from the top of `borderBox`;
  /// nil for a box whose baselines are its lines'.
  var tableBaseline: Double?

  /// The box the border's outer edge follows, in the same coordinates as
  /// `borderBox`: a table's `tableGrid`, or `borderBox` itself.
  public var decorationBox: Rectangle {
    guard var box = tableGrid else { return borderBox }
    box.origin.x += borderBox.origin.x
    box.origin.y += borderBox.origin.y
    return box
  }

  /// The padding box, in the same coordinates as `borderBox`: what
  /// `overflow` clips to and what a background fills by default along with
  /// the border area.
  public var paddingBox: Rectangle {
    let box = decorationBox
    return Rectangle(
      left: box.origin.x + border.left,
      top: box.origin.y + border.top,
      width: box.size.width - border.horizontal,
      height: box.size.height - border.vertical
    )
  }

  /// The content box, in the same coordinates as `borderBox`.
  public var contentBox: Rectangle {
    let box = decorationBox
    return Rectangle(
      left: box.origin.x + border.left + padding.left,
      top: box.origin.y + border.top + padding.top,
      width: box.size.width - border.horizontal - padding.horizontal,
      height: box.size.height - border.vertical - padding.vertical
    )
  }

  /// Creates a box fragment.
  public init(
    kind: BoxFragmentKind,
    node: StyledNodeID?,
    borderBox: Rectangle,
    margin: EdgeSizes = .zero,
    border: EdgeSizes = .zero,
    padding: EdgeSizes = .zero,
    tableGrid: Rectangle? = nil,
    children: [Fragment] = []
  ) {
    self.kind = kind
    self.node = node
    self.borderBox = borderBox
    self.margin = margin
    self.border = border
    self.padding = padding
    self.tableGrid = tableGrid
    self.children = children
  }
}
