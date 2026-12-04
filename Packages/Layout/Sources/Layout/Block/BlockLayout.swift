import DisplayList
import StyleOutput

/// What laying out the inside of a block container comes to, before the
/// container's own height and margins are settled.
struct BlockContents: Sendable {
  /// The fragments of the contents, placed relative to the container's
  /// border box.
  var fragments: [Fragment] = []

  /// The distance from the top content edge to the bottom border edge of
  /// the last child that margins did not collapse through, or to the bottom
  /// of the last line box.
  var height = 0.0

  /// The children's margins that collapse with the container's top margin.
  var escapedTop = CollapsingMargin()

  /// The margins below `height` that adjoin the last child's bottom margin.
  var trailing = CollapsingMargin()

  /// Whether there is at least one in-flow block-level child.
  var hasInFlowChildren = false

  /// Whether margins collapse through every in-flow block-level child.
  var hasOnlyCollapsedThroughChildren = true

  /// Whether the container holds line boxes.
  var hasLineBoxes = false
}

/// Lays out block-level boxes in normal flow.
///
/// [CSS 2, section 9.4.1](https://drafts.csswg.org/css2/#block-formatting)
struct BlockLayout {
  /// Sizes a block-level box and places everything inside it.
  func layout(_ box: Box, in containingBlock: ContainingBlock) -> LaidOutBlock {
    let edges = BoxEdges(style: box.style, containingBlockWidth: containingBlock.width)
    let width = BlockWidth(style: box.style, edges: edges, containingBlock: containingBlock)
      .resolved()
    let height = BlockHeight(style: box.style, edges: edges, containingBlock: containingBlock)
    let adjacency = MarginAdjacency(box: box, edges: edges, height: height)
    let inside = ContainingBlock(
      width: width.content,
      height: height.forChildren,
      direction: box.style.direction
    )
    let contents = layoutContents(of: box, in: inside, edges: edges, adjacency: adjacency)

    // Section 10.6.3: "If 'margin-top', or 'margin-bottom' are 'auto', their
    // used value is 0." Percentages refer to the containing block's width.
    let marginTop = box.style.marginTop.lengthPercentage?.resolved(against: containingBlock.width)
    let marginBottom = box.style.marginBottom.lengthPercentage?
      .resolved(against: containingBlock.width)
    var result = LaidOutBlock(
      fragment: BoxFragment(
        kind: .block,
        node: box.node,
        borderBox: Rectangle(left: width.marginLeft, top: 0, width: width.content, height: 0),
        margin: EdgeSizes(
          top: marginTop ?? 0,
          right: width.marginRight,
          bottom: marginBottom ?? 0,
          left: width.marginLeft
        ),
        border: edges.border,
        padding: edges.padding,
        children: contents.fragments
      ),
      marginTop: CollapsingMargin(marginTop ?? 0),
      marginBottom: CollapsingMargin(marginBottom ?? 0),
      collapsesThrough: adjacency.ownMarginsAdjoin(contents: contents)
    )
    let contentHeight = settleVertically(&result, contents: contents, adjacency: adjacency)
    result.fragment.borderBox.size.width += edges.horizontal
    result.fragment.borderBox.size.height = contentHeight + edges.vertical
    return result
  }

  /// Adds the children's margins that collapse with the box's own to
  /// `block`, and answers the used height of the content box.
  ///
  /// [CSS 2, section 10.6.3](https://drafts.csswg.org/css2/#normal-block):
  /// "The element's height is the distance from its top content edge to the
  /// first applicable of the following:
  ///
  /// 1. the bottom edge of the last line box, if the box establishes a
  ///    inline formatting context with one or more lines
  /// 2. the bottom edge of the bottom (possibly collapsed) margin of its
  ///    last in-flow child, if the child's bottom margin does not collapse
  ///    with the element's bottom margin
  /// 3. the bottom border edge of the last in-flow child whose top margin
  ///    doesn't collapse with the element's bottom margin
  /// 4. zero, otherwise"
  private func settleVertically(
    _ block: inout LaidOutBlock,
    contents: BlockContents,
    adjacency: MarginAdjacency
  ) -> Double {
    block.marginTop.include(contents.escapedTop)
    let lastChildJoinedTop =
      contents.hasInFlowChildren && contents.hasOnlyCollapsedThroughChildren
      && adjacency.topAdjoinsFirstChild
    var contentHeight = contents.height
    if adjacency.bottomAdjoinsLastChild(lastChildJoinedTop: lastChildJoinedTop) {
      block.marginBottom.include(contents.trailing)
    } else {
      contentHeight += contents.trailing.resolved
    }
    return adjacency.height.used(contentHeight: contentHeight)
  }

  /// Lays out what is inside a block container: block-level boxes one under
  /// the other, or inline-level boxes in lines.
  private func layoutContents(
    of box: Box,
    in containingBlock: ContainingBlock,
    edges: BoxEdges,
    adjacency: MarginAdjacency
  ) -> BlockContents {
    guard box.children.contains(where: \.isBlockLevel) else {
      // Inline formatting contexts are not laid out yet: a block container
      // of inline-level boxes has no line boxes and so no content height.
      return BlockContents()
    }
    var flow = BlockFlow(
      topAdjoinsFirstChild: adjacency.topAdjoinsFirstChild,
      contentOrigin: Point(
        x: edges.border.left + edges.padding.left,
        y: edges.border.top + edges.padding.top
      )
    )
    for child in box.children {
      flow.place(layout(child, in: containingBlock))
    }
    return BlockContents(
      fragments: flow.fragments,
      height: flow.cursor,
      escapedTop: flow.escapedTop,
      trailing: flow.trailing,
      hasInFlowChildren: true,
      hasOnlyCollapsedThroughChildren: flow.hasOnlyCollapsedThroughChildren
    )
  }
}
