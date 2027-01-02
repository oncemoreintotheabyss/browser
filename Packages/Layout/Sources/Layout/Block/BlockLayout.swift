import DisplayList
import StyleOutput

/// Lays out block-level boxes in normal flow.
///
/// [CSS 2, section 9.4.1](https://drafts.csswg.org/css2/#block-formatting)
struct BlockLayout {
  let measurer: StyledTextMeasurer
  /// Whether the document is in quirks mode.
  var isQuirksMode = false

  /// Sizes a block-level box at `position` in its block formatting context
  /// and places everything inside it. The floats of that context are in
  /// `floats`, and the floats inside the box are added to them; a box that
  /// establishes a block formatting context of its own keeps its floats to
  /// itself and does not look at `position`.
  ///
  /// `width` replaces the used width and horizontal margins, for a box that
  /// avoids floats or is absolutely positioned. `height` replaces the
  /// content height `height` asks for (`min-height` and `max-height` still
  /// apply), for an absolutely positioned box whose `top` and `bottom` set
  /// it.
  func layout(
    _ box: Box,
    in containingBlock: ContainingBlock,
    at position: FlowPosition,
    floats: inout FloatContext,
    width: BlockWidth.Solution? = nil,
    height specifiedHeight: Double? = nil
  ) -> LaidOutBlock {
    let containingBlock = containingBlock.seen(by: box)
    if let content = box.replaced {
      return layoutReplaced(box, content: content, in: containingBlock, width: width)
    }
    let edges = BoxEdges(style: box.style, containingBlockWidth: containingBlock.width)
    let width = width ?? usedWidth(of: box, edges: edges, in: containingBlock)
    var height = BlockHeight(style: box.style, edges: edges, containingBlock: containingBlock)
    let captions = TableCaptions(
      of: box, width: width.content + edges.horizontal, blockLayout: self)
    if let specifiedHeight {
      height.specified = max(0, specifiedHeight - captions.height)
    }
    let legend = renderedLegend(of: box, edges: edges, width: width.content)
    height = height.shortened(by: legend?.spill ?? 0)
    let contentEdges = legend?.contentEdges(of: edges) ?? edges
    let adjacency = MarginAdjacency(box: box, edges: contentEdges, height: height)
    let inside = childContainingBlock(
      of: adjacency, width: width.content, in: containingBlock)
    let (marginTop, marginBottom) = Self.verticalMargins(of: box.style, in: containingBlock)
    let frame = position.frame(marginTop: marginTop, marginLeft: width.marginLeft)
    let contents = layoutOwnContents(adjacency, in: inside, frame: frame, floats: &floats)
    var result = LaidOutBlock(
      fragment: BoxFragment(
        kind: box.kind == .atomicInline ? .atomicInline : .block,
        node: box.node,
        borderBox: Rectangle(left: width.marginLeft, top: 0, width: width.content, height: 0),
        margin: EdgeSizes(
          top: marginTop,
          right: width.marginRight,
          bottom: marginBottom,
          left: width.marginLeft
        ),
        border: edges.border,
        padding: edges.padding,
        children: (legend.map { [.box($0.fragment)] } ?? []) + contents.fragments
      ),
      marginTop: CollapsingMargin(marginTop),
      marginBottom: CollapsingMargin(marginBottom),
      collapsesThrough: adjacency.ownMarginsAdjoin(contents: contents),
      relativeOffset: RelativeOffset.of(box.style, in: containingBlock)
    )
    let contentHeight = settleVertically(&result, contents: contents, adjacency: adjacency)
    result.fragment.borderBox.size.width += edges.horizontal
    result.fragment.borderBox.size.height = contentHeight + contentEdges.vertical
    captions.wrap(&result)
    OutsideMarker(blockLayout: self).place(of: box, in: &result.fragment, containingBlock: inside)
    return result
  }

  /// Lays out what is inside a box whose border box is at `frame` in the
  /// block formatting context of `floats`, unless it establishes its own.
  private func layoutOwnContents(
    _ adjacency: MarginAdjacency, in inside: ContainingBlock, frame: BlockFrame,
    floats: inout FloatContext
  ) -> BlockContents {
    guard adjacency.box.establishesBlockFormattingContext else {
      return layoutContents(adjacency, in: inside, frame: frame, floats: &floats)
    }
    var own = FloatContext()
    own.lineClamp = adjacency.box.lineClamp.map { LineClamp(limit: $0) }
    return layoutContents(adjacency, in: inside, frame: .formattingContextRoot, floats: &own)
  }

  /// The containing block a box forms for its children: its content
  /// width, its height when definite, and in quirks mode the height of the
  /// percentage height calculation quirk.
  private func childContainingBlock(
    of adjacency: MarginAdjacency, width: Double, in containingBlock: ContainingBlock
  ) -> ContainingBlock {
    let box = adjacency.box
    let height = adjacency.height.forChildren
    return ContainingBlock(
      width: width,
      height: height,
      direction: box.style.direction,
      textAlign: box.style.textAlign,
      quirkHeight: isQuirksMode
        ? PercentageHeightQuirk.height(
          forChildrenOf: box, forChildren: height, in: containingBlock) : nil,
      ignoresTopMargin: adjacency.topAdjoinsFirstChild,
      ignoresBottomMargin: adjacency.hasNoBottomEdge
    )
  }

  /// A fieldset's rendered legend laid out over its top border, or nil
  /// when the box has none. The legend's containing block is the
  /// fieldset's content width; its percentage heights are `auto`.
  private func renderedLegend(of box: Box, edges: BoxEdges, width: Double) -> RenderedLegend? {
    guard let legend = box.renderedLegends.first else { return nil }
    let containingBlock = ContainingBlock(width: width, height: nil, direction: box.style.direction)
    return RenderedLegend(
      laying: legend, fieldsetEdges: edges, in: containingBlock, blockLayout: self)
  }

  /// The used top and bottom margins.
  ///
  /// Sections 10.6.2 and 10.6.3: "If 'margin-top', or 'margin-bottom' are
  /// 'auto', their used value is 0." Percentages refer to the containing
  /// block's width.
  static func verticalMargins(
    of style: ComputedStyle,
    in containingBlock: ContainingBlock
  ) -> (top: Double, bottom: Double) {
    (
      style.marginTop.lengthPercentage?.resolved(against: containingBlock.width) ?? 0,
      style.marginBottom.lengthPercentage?.resolved(against: containingBlock.width) ?? 0
    )
  }

  /// The used width and horizontal margins: shrink-to-fit for inline-blocks
  /// and floats (CSS 2, sections 10.3.9 and 10.3.5), section 10.3.3's
  /// equation for the rest.
  private func usedWidth(
    of box: Box,
    edges: BoxEdges,
    in containingBlock: ContainingBlock
  ) -> BlockWidth.Solution {
    let isShrinkToFit = box.kind == .atomicInline || box.isFloat
    let rules = BlockWidth(
      box: Self.sizedByBlockSize(box), edges: edges, containingBlock: containingBlock,
      measurer: measurer, needsContents: isShrinkToFit || box.isTable)
    if box.isTable { return rules.resolvedTable(isShrinkToFit: isShrinkToFit) }
    return isShrinkToFit ? rules.resolvedShrinkingToFit() : rules.resolved()
  }

  /// A flex container in a vertical writing mode whose `width` is `auto`,
  /// with `max-content` as its `width`: its width is its block size, and an
  /// `auto` block size comes from the contents
  /// ([CSS Writing Modes 4, section 7.3](https://drafts.csswg.org/css-writing-modes-4/#orthogonal-auto)),
  /// which for a flex container is the sum of its lines' cross sizes, its
  /// max-content width (`IntrinsicWidths+Flex`). Block containers in
  /// vertical writing modes are still laid out as horizontal ones.
  private static func sizedByBlockSize(_ box: Box) -> Box {
    guard box.isFlexContainer, box.style.writingMode != .horizontalTopToBottom,
      box.style.width == .auto
    else { return box }
    var box = box
    box.style.width = .maxContent
    return box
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
  ///
  /// [Section 10.6.7](https://drafts.csswg.org/css2/#root-height), for a
  /// box that establishes a block formatting context: "In addition, if the
  /// element has any floating descendants whose bottom margin edge is below
  /// the element's bottom content edge, then the height is increased to
  /// include those edges. Only floats that participate in this block
  /// formatting context are taken into account".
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
    if let floatsBottom = contents.floatsBottom {
      contentHeight = max(contentHeight, floatsBottom)
    }
    block.contentHeight = contentHeight
    block.fragment.tableBaseline = contents.tableBaseline
    block.fragment.collapsedBorders = contents.collapsedBorders
    return adjacency.height.used(contentHeight: contentHeight)
  }
}
