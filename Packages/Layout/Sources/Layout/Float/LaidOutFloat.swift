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

  init(node: StyledNodeID, block: LaidOutBlock, placement: FloatToPlace) {
    self.node = node
    self.block = block
    self.placement = placement
  }

  /// A stand-in for `box` that only has a width, for intrinsic widths, in a container whose
  /// `direction` is `direction`.
  init(measuring box: Box, width: Double, direction: Direction) {
    node = box.node ?? StyledNodeID(index: -1)
    block = LaidOutBlock(
      fragment: BoxFragment(
        kind: .block,
        node: box.node,
        borderBox: Rectangle(left: 0, top: 0, width: width, height: 0)
      ),
      marginTop: CollapsingMargin(),
      marginBottom: CollapsingMargin(),
      collapsesThrough: false
    )
    placement = FloatToPlace(
      node: node,
      side: box.style.float.physical(in: direction),
      clear: box.style.clear.physical(in: direction),
      size: Size(width: width, height: 0),
      containingBlockLeft: 0,
      containingBlockRight: width
    )
  }

  /// The float's fragment once the float context has placed it, relative
  /// to the border box of the block container whose border box is at
  /// `containerOrigin` in the block formatting context. Relative
  /// positioning moves it after that, as it does any box (CSS 2, section
  /// 9.4.3: "Once a box has been laid out according to the normal flow or
  /// floated, it may be shifted relative to this position").
  ///
  /// A float still waiting to be placed when its container is done (see
  /// ``FloatQueue``) is put at ``provisionalOrigin(containerTop:)`` for now.
  func fragment(in context: FloatContext, containerOrigin: Point) -> BoxFragment {
    var fragment = block.fragment
    let marginBox =
      context.placements[node] ?? provisionalOrigin(containerTop: containerOrigin.y)
    fragment.borderBox.origin = Point(
      x: marginBox.x + fragment.margin.left - containerOrigin.x + block.relativeOffset.x,
      y: marginBox.y + fragment.margin.top - containerOrigin.y + block.relativeOffset.y
    )
    return fragment
  }

  /// Where the float's margin box goes if nothing is in its way: at the top
  /// of its container, on its side.
  func provisionalOrigin(containerTop: Double) -> Point {
    Point(
      x: placement.side == .right
        ? placement.containingBlockRight - placement.size.width : placement.containingBlockLeft,
      y: containerTop
    )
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
        side: box.style.float.physical(in: containingBlock.direction),
        clear: box.style.clear.physical(in: containingBlock.direction),
        size: size,
        containingBlockLeft: containingBlockLeft,
        containingBlockRight: containingBlockLeft + containingBlock.width
      )
    )
  }
}
