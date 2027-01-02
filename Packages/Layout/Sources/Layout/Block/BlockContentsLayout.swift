import DisplayList
import StyleOutput

extension BlockLayout {
  /// Lays out what is inside a block container: block-level boxes one under
  /// the other, or inline-level boxes in lines. `frame` is where the
  /// container's border box is in the block formatting context whose floats
  /// are `floats`.
  ///
  /// `adjacency` holds the container and its edges.
  func layoutContents(
    _ adjacency: MarginAdjacency,
    in containingBlock: ContainingBlock,
    frame: BlockFrame,
    floats: inout FloatContext
  ) -> BlockContents {
    let box = adjacency.box
    let edges = adjacency.edges
    let contentOrigin = Point(
      x: edges.border.left + edges.padding.left,
      y: edges.border.top + edges.padding.top
    )
    if box.isTable {
      return TableLayout(blockLayout: self, table: box, inside: containingBlock)
        .layout(contentOrigin: contentOrigin)
    }
    if box.isFlexContainer {
      // A flex fieldset lays its items out in its anonymous content box,
      // which takes only its `height` (HTML, section 15.3.13).
      let height = box.isFieldset ? adjacency.height.withoutLimits : adjacency.height
      let layout = FlexLayout(
        blockLayout: self, container: box, inside: containingBlock, height: height)
      return layout.layout(contentOrigin: contentOrigin)
    }
    if box.isGridContainer {
      return GridLayout(
        blockLayout: self, container: box, inside: containingBlock, heights: adjacency.height
      )
      .layout(contentOrigin: contentOrigin)
    }
    var contents: BlockContents
    if Self.holdsBlocks(box) {
      var flow = BlockFlow(
        topAdjoinsFirstChild: adjacency.topAdjoinsFirstChild,
        contentOrigin: contentOrigin,
        frame: frame
      )
      contents = layoutBlocks(of: box, in: containingBlock, flow: &flow, floats: &floats)
    } else {
      if !box.children.isEmpty {
        // Inline content goes in line boxes, which margins do not collapse
        // through.
        floats.placeQueued(at: frame.top)
      }
      let lineFrame = LineFrame(
        origin: contentOrigin,
        position: Point(x: frame.left + contentOrigin.x, y: frame.top + contentOrigin.y),
        width: containingBlock.width
      )
      contents = layoutLines(of: box, in: containingBlock, frame: lineFrame, floats: &floats)
    }
    // "its automatic block size will not take into account any visually
    // suppressed boxes, nor any clipped float" (CSS Overflow 4, section 5.3.1).
    if box.establishesBlockFormattingContext, !floats.isPastClampPoint,
      let bottom = floats.lowestBottom
    {
      contents.floatsBottom = bottom - frame.top - contentOrigin.y
    }
    return contents
  }

  /// Whether a block container's children are laid out one under the other
  /// rather than in lines: when one of them is a block in normal flow, or
  /// when they are all floats (and white space that collapses away), which
  /// makes no line boxes.
  private static func holdsBlocks(_ box: Box) -> Bool {
    if box.children.contains(where: \.isInFlowBlockLevel) { return true }
    return box.children.contains(where: \.isOutOfFlow)
      && box.children.allSatisfy(\.isCollapsibleWhiteSpaceOrOutOfFlow)
  }

  /// Lays out the children of a block container that holds blocks, in
  /// `flow`.
  private func layoutBlocks(
    of box: Box,
    in containingBlock: ContainingBlock,
    flow: inout BlockFlow,
    floats: inout FloatContext
  ) -> BlockContents {
    if !flow.topAdjoinsFirstChild {
      // A top border or padding, or a new formatting context, settles
      // where the margins above end.
      floats.placeQueued(at: flow.frame.top)
    }
    let clampOutside = floats.lineClamp
    var flowAtClampPoint: BlockFlow?
    for (index, child) in box.children.enumerated() where !child.isCollapsibleWhiteSpace {
      if let clampOutside, !clampOutside.isPassed {
        floats.lineClamp?.isFollowed =
          clampOutside.isFollowed
          || box.children[(index + 1)...].contains(where: \.isInFlowBlockLevel)
      }
      layoutChild(child, in: containingBlock, flow: &flow, floats: &floats)
      if !floats.provisional.isEmpty {
        flow.moveSettledFloats(context: &floats)
      }
      if clampOutside?.isPassed == false, floats.isPastClampPoint, flowAtClampPoint == nil {
        flowAtClampPoint = flow
        flow.isPastClampPoint = true
      }
    }
    floats.lineClamp?.isFollowed = clampOutside?.isFollowed ?? false
    // Floats still waiting go where the margins gathered so far end, unless
    // those margins collapse with the container's own top margin and that
    // with its parent's, when they wait on: the container is placed at its
    // parent's top, and whatever settles that settles them.
    if !floats.queue.isEmpty, !(flow.isAtUnsettledTop && flow.frame.joinsContainerTop) {
      floats.placeQueued(at: flow.endPosition)
      flow.moveSettledFloats(context: &floats)
    }
    flow.finish(floatContext: &floats)
    // The box ends where the clamp point is.
    let end = flowAtClampPoint ?? flow
    return BlockContents(
      fragments: flow.fragments,
      height: end.cursor,
      escapedTop: end.escapedTop,
      trailing: end.trailing,
      hasInFlowChildren: box.children.contains(where: \.isInFlowBlockLevel),
      hasOnlyCollapsedThroughChildren: end.hasOnlyCollapsedThroughChildren
    )
  }

  /// Lays out one child of a block container whose children are block-level
  /// boxes, and places it in `flow`.
  private func layoutChild(
    _ child: Box,
    in containingBlock: ContainingBlock,
    flow: inout BlockFlow,
    floats: inout FloatContext
  ) {
    if child.isAbsolutelyPositioned, let node = child.node {
      flow.addStaticPosition(of: node, width: containingBlock.width)
      return
    }
    let containingBlockLeft = flow.frame.left + flow.contentOrigin.x
    if child.isFloat {
      let float = layoutFloat(child, in: containingBlock, containingBlockLeft: containingBlockLeft)
      if flow.isAtUnsettledTop || !floats.queue.isEmpty {
        floats.queue.append(float.placement)
      } else {
        _ = floats.place(float.placement, minimumTop: flow.endPosition)
      }
      flow.add(float)
      return
    }
    if child.establishesBlockFormattingContext {
      layoutAvoidingFloats(child, in: containingBlock, flow: &flow, floats: &floats)
      return
    }
    if child.style.clear != .none,
      layoutWithClearance(child, in: containingBlock, flow: &flow, floats: &floats)
    {
      return
    }
    let position = flow.nextPosition(containingBlockLeft: containingBlockLeft)
    let laidOut = layout(child, in: containingBlock, at: position, floats: &floats)
    place(laidOut, at: position, in: &flow, floats: &floats)
  }

  /// Places a block laid out at `position` in `flow`.
  func place(
    _ laidOut: LaidOutBlock,
    at position: FlowPosition,
    in flow: inout BlockFlow,
    floats: inout FloatContext
  ) {
    flow.place(laidOut)
    if !laidOut.collapsesThrough, !floats.queue.isEmpty {
      // A box with nothing inside that settles its position (an empty box
      // with a height) still ends the margins above.
      floats.placeQueued(at: position.top(marginTop: laidOut.marginTop))
    }
  }

  /// Lays out a block container's inline-level children in line boxes: the
  /// inline formatting context it establishes
  /// ([CSS 2, section 9.4.2](https://drafts.csswg.org/css2/#inline-formatting)).
  private func layoutLines(
    of box: Box,
    in containingBlock: ContainingBlock,
    frame: LineFrame,
    floats: inout FloatContext
  ) -> BlockContents {
    guard !box.children.isEmpty else { return BlockContents() }
    var builder = InlineContentBuilder(
      measurer: measurer,
      containingBlock: containingBlock,
      layoutAtomic: { atomic in
        var unused = FloatContext()
        return layout(atomic, in: containingBlock, at: .origin, floats: &unused)
      },
      layoutFloat: { float in
        layoutFloat(float, in: containingBlock, containingBlockLeft: frame.position.x)
      }
    )
    let content = builder.build(box.children, container: box.style)
    var layout = InlineLayout(measurer: measurer, overflow: LineOverflow(of: box))
    if floats.lineClamp != nil, let node = box.node ?? box.enclosingNode {
      layout.ellipsis = measurer.ellipsis(for: node, style: box.style)
    }
    let lines = layout.layout(
      content,
      container: box.style,
      frame: frame,
      floats: &floats
    )
    return BlockContents(
      fragments: lines.fragments,
      height: lines.height,
      hasLineBoxes: lines.hasLines
    )
  }
}
