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
    guard box.children.contains(where: \.isBlockLevel) else {
      return layoutLines(of: box, in: containingBlock, origin: contentOrigin)
    }
    var flow = BlockFlow(
      topAdjoinsFirstChild: adjacency.topAdjoinsFirstChild,
      contentOrigin: contentOrigin,
      frame: frame
    )
    let containingBlockLeft = frame.left + contentOrigin.x
    for child in box.children {
      let position = flow.nextPosition(containingBlockLeft: containingBlockLeft)
      flow.place(layout(child, in: containingBlock, at: position, floats: &floats))
    }
    flow.finish(floatContext: floats)
    return BlockContents(
      fragments: flow.fragments,
      height: flow.cursor,
      escapedTop: flow.escapedTop,
      trailing: flow.trailing,
      hasInFlowChildren: true,
      hasOnlyCollapsedThroughChildren: flow.hasOnlyCollapsedThroughChildren
    )
  }

  /// Lays out a block container's inline-level children in line boxes: the
  /// inline formatting context it establishes
  /// ([CSS 2, section 9.4.2](https://drafts.csswg.org/css2/#inline-formatting)).
  private func layoutLines(
    of box: Box,
    in containingBlock: ContainingBlock,
    origin: Point
  ) -> BlockContents {
    guard !box.children.isEmpty else { return BlockContents() }
    var builder = InlineContentBuilder(
      measurer: measurer,
      containingBlock: containingBlock,
      layoutAtomic: { atomic in
        var unused = FloatContext()
        return layout(atomic, in: containingBlock, at: .origin, floats: &unused)
      }
    )
    let content = builder.build(box.children)
    let lines = InlineLayout(measurer: measurer).layout(
      content,
      container: box.style,
      width: containingBlock.width,
      origin: origin
    )
    return BlockContents(
      fragments: lines.lines,
      height: lines.height,
      hasLineBoxes: !lines.lines.isEmpty
    )
  }
}
