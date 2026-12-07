import DisplayList
import StyleOutput

extension BlockLayout {
  /// Sizes a replaced box (an image) and gives it its margins. It has no
  /// children to lay out: its content box is where the image goes.
  ///
  /// [CSS 2, section 10.3.4](https://drafts.csswg.org/css2/#block-replaced-width):
  /// for a block-level replaced element in normal flow, "The used value of
  /// 'width' is determined as for inline replaced elements. Then the rules
  /// for non-replaced block-level elements are applied to determine the
  /// margins." Sections 10.3.2 and 10.3.6, for inline and floating ones: "A
  /// computed value of 'auto' for 'margin-left' or 'margin-right' becomes a
  /// used value of '0'." Section 10.6.2: "If 'margin-top', or
  /// 'margin-bottom' are 'auto', their used value is 0."
  ///
  /// `given` is the margins a caller worked out already (beside floats, or
  /// absolutely positioned): its left margin is where the box goes.
  func layoutReplaced(
    _ box: Box,
    content: ReplacedContent,
    in containingBlock: ContainingBlock,
    width given: BlockWidth.Solution?
  ) -> LaidOutBlock {
    let style = box.style
    let edges = BoxEdges(style: style, containingBlockWidth: containingBlock.width)
    let size = ReplacedSize(of: box, content: content, edges: edges, in: containingBlock)
    let rules = BlockWidth(style: style, edges: edges, containingBlock: containingBlock)
    let horizontal: BlockWidth.Solution
    if let given {
      horizontal = given
    } else if box.kind == .atomicInline || box.isFloat || box.isOutOfFlow {
      horizontal = BlockWidth.Solution(
        content: size.width,
        marginLeft: rules.margin(style.marginLeft) ?? 0,
        marginRight: rules.margin(style.marginRight) ?? 0
      )
    } else {
      horizontal = rules.resolved(width: size.width)
    }
    let (marginTop, marginBottom) = Self.verticalMargins(of: style, in: containingBlock)
    let fragment = BoxFragment(
      kind: box.kind == .atomicInline ? .atomicInline : .block,
      node: box.node,
      borderBox: Rectangle(
        left: horizontal.marginLeft,
        top: 0,
        width: size.width + edges.horizontal,
        height: size.height + edges.vertical
      ),
      margin: EdgeSizes(
        top: marginTop,
        right: horizontal.marginRight,
        bottom: marginBottom,
        left: horizontal.marginLeft
      ),
      border: edges.border,
      padding: edges.padding
    )
    // A replaced element is not a block container, so nothing inside it
    // can separate its margins or join them: they never collapse through.
    return LaidOutBlock(
      fragment: fragment,
      marginTop: CollapsingMargin(marginTop),
      marginBottom: CollapsingMargin(marginBottom),
      collapsesThrough: false,
      relativeOffset: RelativeOffset.of(style, in: containingBlock)
    )
  }
}
