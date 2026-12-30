import DisplayList
import StyleOutput

/// Sizes and places one absolutely positioned box in its containing block.
///
/// [CSS 2, section 10.3.7](https://drafts.csswg.org/css2/#abs-non-replaced-width)
/// for the width and horizontal margins, [section 10.6.4](https://drafts.csswg.org/css2/#abs-non-replaced-height)
/// for the height and vertical margins, and sections 10.4 and 10.7 for the
/// minimum and maximum sizes. The box establishes a block formatting
/// context, so an `auto` height takes in its floats (section 10.6.7).
struct AbsoluteBoxLayout {
  let blockLayout: BlockLayout

  /// The box's fragment, with its border box in the same coordinates as
  /// `containingBlock` (the containing block's padding box) and
  /// `staticPosition` (its placeholder, or the static-position rectangle).
  /// `direction` is the containing block's. `staticAlignment`, when given,
  /// is where in the static-position rectangle the box goes on each axis;
  /// otherwise it goes at the rectangle's left (right when the box is right
  /// to left) and top. `staticOverflowAlignment` is where it goes instead on
  /// an axis with `safe` alignment when it overflows.
  func layout(
    _ box: Box,
    in containingBlock: Rectangle,
    direction: Direction,
    staticPosition: Rectangle,
    staticAlignment: (horizontal: StaticAlignment, vertical: StaticAlignment)? = nil,
    staticOverflowAlignment: (horizontal: StaticAlignment?, vertical: StaticAlignment?) = (nil, nil)
  ) -> BoxFragment {
    var inside = ContainingBlock(
      width: containingBlock.size.width,
      height: containingBlock.size.height,
      direction: direction
    )
    let edges = BoxEdges(style: box.style, containingBlockWidth: inside.width)
    var horizontal = horizontalAxis(
      box.style, edges: edges, in: containingBlock, direction: direction,
      staticPosition: staticPosition)
    var vertical = verticalAxis(
      box.style, edges: edges, in: containingBlock, staticPosition: staticPosition)
    if let staticAlignment {
      horizontal.staticAlignment = staticAlignment.horizontal
      vertical.staticAlignment = staticAlignment.vertical
    }
    horizontal.staticOverflowAlignment = staticOverflowAlignment.horizontal
    vertical.staticOverflowAlignment = staticOverflowAlignment.vertical
    inside.stretchWidth = horizontal.stretchSpace
    inside.stretchHeight = vertical.stretchSpace
    let width = usedWidth(of: box, edges: edges, in: inside, axis: horizontal)
    let across = horizontal.solved(size: width)
    // Rule 5 of section 10.6.4: "'height' is 'auto', 'top' and 'bottom' are
    // not 'auto', then 'auto' values for 'margin-top' and 'margin-bottom'
    // are set to 0 and solve for 'height'". Otherwise an `auto` height is
    // the content's (rules 1 and 3, and all three `auto`).
    let heights = BlockHeight(style: box.style, edges: edges, containingBlock: inside)
    let heightFromInsets = heights.specified == nil ? vertical.sizeBetweenInsets : nil
    var unused = FloatContext()
    var fragment = blockLayout.layout(
      box,
      in: inside,
      at: .origin,
      floats: &unused,
      width: BlockWidth.Solution(
        content: width, marginLeft: across.marginStart, marginRight: across.marginEnd),
      height: heightFromInsets
    ).fragment
    // The used height, `min-height` and `max-height` applied, is then
    // taken as given: section 10.7 applies the rules again "using the value
    // of 'max-height' as the computed value for 'height'".
    let down = vertical.solved(size: fragment.borderBox.size.height - edges.vertical)
    fragment.borderBox.origin = Point(
      x: containingBlock.origin.x + across.start + across.marginStart,
      y: containingBlock.origin.y + down.start + down.marginStart
    )
    fragment.margin = EdgeSizes(
      top: down.marginStart,
      right: across.marginEnd,
      bottom: down.marginEnd,
      left: across.marginStart
    )
    return fragment
  }

  /// The used content width: `width`, or rule 5's width between the insets,
  /// or shrink-to-fit (rules 1 and 3, and all three `auto`), then
  /// `max-width` and `min-width` (section 10.4).
  private func usedWidth(
    of box: Box,
    edges: BoxEdges,
    in containingBlock: ContainingBlock,
    axis: AbsoluteAxis
  ) -> Double {
    let rules = BlockWidth(
      box: box, edges: edges, containingBlock: containingBlock, measurer: blockLayout.measurer)
    // `fit-content` here fills the space the insets leave, as shrink-to-fit
    // does.
    let available = axis.availableSize
    var width =
      rules.preferred(box.style.width, available: available)
      ?? axis.sizeBetweenInsets
      ?? shrinkToFit(box, available: available)
    if let maximum = rules.maximum(available: available), width > maximum {
      width = maximum
    }
    if let minimum = rules.minimum(available: available), width < minimum {
      width = minimum
    }
    return width
  }

  /// Section 10.3.7: "the shrink-to-fit width is min(max(preferred minimum
  /// width, available width), preferred width)".
  private func shrinkToFit(_ box: Box, available: Double) -> Double {
    let contents = IntrinsicWidths(measurer: blockLayout.measurer).contentSizes(of: box)
    return min(max(contents.minimum, available), contents.maximum)
  }

  /// The horizontal equation. Percentages refer to the containing block's
  /// width. The static position is placed from the right when the box is
  /// right to left: section 10.3.7 asks for the direction of "the element
  /// establishing the static-position containing block", and the box
  /// inherits its direction from there unless it sets its own.
  private func horizontalAxis(
    _ style: ComputedStyle,
    edges: BoxEdges,
    in containingBlock: Rectangle,
    direction: Direction,
    staticPosition: Rectangle
  ) -> AbsoluteAxis {
    let width = containingBlock.size.width
    let resolve = { (value: LengthPercentageOrAuto) in
      value.lengthPercentage?.resolved(against: width)
    }
    let containingBlockRight = containingBlock.origin.x + width
    return AbsoluteAxis(
      containingBlockSize: width,
      startInset: resolve(style.left),
      endInset: resolve(style.right),
      marginStart: resolve(style.marginLeft),
      marginEnd: resolve(style.marginRight),
      edges: edges.horizontal,
      staticStart: staticPosition.origin.x - containingBlock.origin.x,
      staticEnd: containingBlockRight - staticPosition.origin.x - staticPosition.size.width,
      staticAlignment: style.direction == .rightToLeft ? .end : .start,
      endGivesWay: direction == .leftToRight,
      centersWithNegativeMargins: false
    )
  }

  /// The vertical equation. Insets refer to the containing block's height
  /// and margins to its width, as everywhere (section 8.3).
  private func verticalAxis(
    _ style: ComputedStyle,
    edges: BoxEdges,
    in containingBlock: Rectangle,
    staticPosition: Rectangle
  ) -> AbsoluteAxis {
    let height = containingBlock.size.height
    let width = containingBlock.size.width
    return AbsoluteAxis(
      containingBlockSize: height,
      startInset: style.top.lengthPercentage?.resolved(against: height),
      endInset: style.bottom.lengthPercentage?.resolved(against: height),
      marginStart: style.marginTop.lengthPercentage?.resolved(against: width),
      marginEnd: style.marginBottom.lengthPercentage?.resolved(against: width),
      edges: edges.vertical,
      staticStart: staticPosition.origin.y - containingBlock.origin.y,
      staticEnd: containingBlock.origin.y + height - staticPosition.origin.y
        - staticPosition.size.height
    )
  }
}
