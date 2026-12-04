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
    var contents: BlockContents
    if box.children.contains(where: \.isInFlowBlockLevel) {
      var flow = BlockFlow(
        topAdjoinsFirstChild: adjacency.topAdjoinsFirstChild,
        contentOrigin: contentOrigin,
        frame: frame
      )
      if !adjacency.topAdjoinsFirstChild {
        // A top border or padding, or a new formatting context, settles
        // where the margins above end.
        floats.placeQueued(at: frame.top)
      }
      for child in box.children {
        layoutChild(child, in: containingBlock, flow: &flow, floats: &floats)
      }
      if !floats.queue.isEmpty {
        floats.placeQueued(at: flow.endPosition)
      }
      flow.finish(floatContext: floats)
      contents = BlockContents(
        fragments: flow.fragments,
        height: flow.cursor,
        escapedTop: flow.escapedTop,
        trailing: flow.trailing,
        hasInFlowChildren: true,
        hasOnlyCollapsedThroughChildren: flow.hasOnlyCollapsedThroughChildren
      )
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
    if box.establishesBlockFormattingContext, let bottom = floats.lowestBottom {
      contents.floatsBottom = bottom - frame.top - contentOrigin.y
    }
    return contents
  }

  /// Lays out one child of a block container whose children are block-level
  /// boxes, and places it in `flow`.
  private func layoutChild(
    _ child: Box,
    in containingBlock: ContainingBlock,
    flow: inout BlockFlow,
    floats: inout FloatContext
  ) {
    let containingBlockLeft = flow.frame.left + flow.contentOrigin.x
    if child.isFloat {
      let float = layoutFloat(child, in: containingBlock, containingBlockLeft: containingBlockLeft)
      floats.queue.append(float.placement)
      flow.add(float)
      return
    }
    let position = flow.nextPosition(containingBlockLeft: containingBlockLeft)
    let laidOut = layout(child, in: containingBlock, at: position, floats: &floats)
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
    let content = builder.build(box.children)
    let lines = InlineLayout(measurer: measurer).layout(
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
