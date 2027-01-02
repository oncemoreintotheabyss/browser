import DisplayList
import StyleOutput

/// A table's captions, which its wrapper box holds above and below the box
/// with its border and rows.
///
/// [CSS Tables 3, section 3.11](https://drafts.csswg.org/css-tables-3/#bounding-box-assignment)
///
/// The table's fragment is the wrapper box, and its `tableGrid` says where the
/// bordered box is in it. A caption's containing block is as wide as the
/// table's border box, and has no definite height. The specification
/// collapses the margins between captions; upstream's
/// `tentative/caption.html` does not, and neither does this.
struct TableCaptions {
  private var above: [Fragment] = []
  private var below: [Fragment] = []
  private var heightAbove = 0.0
  private var heightBelow = 0.0

  /// The captions of `box`, laid out for a table whose border box is `width`
  /// wide. None when `box` is not a table.
  init(of box: Box, width: Double, blockLayout: BlockLayout) {
    guard box.isTable else { return }
    let containingBlock = ContainingBlock(
      width: width, height: nil, direction: box.style.direction, textAlign: box.style.textAlign)
    for caption in box.captions {
      var unused = FloatContext()
      let fragment =
        blockLayout.layout(caption, in: containingBlock, at: .origin, floats: &unused).fragment
      if caption.style.captionSide == .bottom {
        Self.stack(fragment, in: &below, height: &heightBelow)
      } else {
        Self.stack(fragment, in: &above, height: &heightAbove)
      }
    }
  }

  /// How much taller than the bordered box the captions make the table.
  var height: Double { heightAbove + heightBelow }

  /// Makes the bordered box `table` the wrapper box around itself and the
  /// captions.
  func wrap(_ table: inout LaidOutBlock) {
    guard !above.isEmpty || !below.isEmpty else { return }
    let size = table.fragment.borderBox.size
    let rows = table.fragment.children.map { Self.moved($0, down: heightAbove) }
    let bottom = below.map { Self.moved($0, down: heightAbove + size.height) }
    table.fragment.children = above + rows + bottom
    table.fragment.tableGrid = Rectangle(
      left: 0, top: heightAbove, width: size.width, height: size.height)
    table.fragment.borderBox.size.height += height
    table.fragment.tableBaseline = table.fragment.tableBaseline.map { $0 + heightAbove }
    table.fragment.collapsedBorders = table.fragment.collapsedBorders?.map {
      var piece = $0
      piece.rectangle.origin.y += heightAbove
      return piece
    }
    table.contentHeight += height
  }

  private static func stack(
    _ caption: BoxFragment, in fragments: inout [Fragment], height: inout Double
  ) {
    var caption = caption
    caption.borderBox.origin.y = height + caption.margin.top
    height += caption.margin.vertical + caption.borderBox.size.height
    fragments.append(.box(caption))
  }

  private static func moved(_ fragment: Fragment, down offset: Double) -> Fragment {
    guard case .box(var box) = fragment else { return fragment }
    box.borderBox.origin.y += offset
    return .box(box)
  }
}

extension Box {
  /// A table's captions, in order.
  var captions: [Box] { children.filter { $0.tablePart == .tableCaption } }
}
