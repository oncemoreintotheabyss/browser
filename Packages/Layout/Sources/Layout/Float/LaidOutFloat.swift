import DisplayList
import StyleOutput

/// A float that has been sized and laid out inside, waiting for the float
/// context to say where it goes.
struct LaidOutFloat: Sendable {
  var node: StyledNodeID

  /// The float's fragment, with its border box at the origin.
  var block: LaidOutBlock

  /// What the float context needs to place it.
  var placement: FloatToPlace

  /// The float's fragment once the float context has placed it, relative
  /// to the border box of the block container whose border box is at
  /// `containerOrigin` in the block formatting context. Relative
  /// positioning moves it after that, as it does any box (CSS 2, section
  /// 9.4.3: "Once a box has been laid out according to the normal flow or
  /// floated, it may be shifted relative to this position").
  func fragment(in context: FloatContext, containerOrigin: Point) -> BoxFragment {
    var fragment = block.fragment
    let marginBox = context.placements[node] ?? .zero
    fragment.borderBox.origin = Point(
      x: marginBox.x + fragment.margin.left - containerOrigin.x + block.relativeOffset.x,
      y: marginBox.y + fragment.margin.top - containerOrigin.y + block.relativeOffset.y
    )
    return fragment
  }
}

extension BlockLayout {
  /// Lays out a float: a box that establishes a block formatting context,
  /// whose `auto` width shrinks to fit (CSS 2, section 10.3.5), whose `auto`
  /// margins are 0, and whose `auto` height takes in the floats inside it
  /// (section 10.6.7). None of that depends on where it goes, so it is done
  /// before it is placed. `containingBlockLeft` is the left edge of the
  /// containing block's content box in the block formatting context.
  func layoutFloat(
    _ box: Box,
    in containingBlock: ContainingBlock,
    containingBlockLeft: Double
  ) -> LaidOutFloat {
    var unused = FloatContext()
    var block = layout(box, in: containingBlock, at: .origin, floats: &unused)
    block.fragment.borderBox.origin = .zero
    let fragment = block.fragment
    let size = Size(
      width: fragment.margin.left + fragment.borderBox.size.width + fragment.margin.right,
      height: fragment.margin.top + fragment.borderBox.size.height + fragment.margin.bottom
    )
    return LaidOutFloat(
      node: box.node ?? StyledNodeID(index: -1),
      block: block,
      placement: FloatToPlace(
        node: box.node ?? StyledNodeID(index: -1),
        side: box.style.float,
        clear: box.style.clear,
        size: size,
        containingBlockLeft: containingBlockLeft,
        containingBlockRight: containingBlockLeft + containingBlock.width
      )
    )
  }
}
