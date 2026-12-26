import DisplayList

extension BlockWidth {
  /// The width and margins of a box that must not overlap floats, put in
  /// the space `band` the floats leave, or nil when it does not fit there.
  /// `containingBlockLeft` is the left edge of the containing block in the
  /// coordinates of `band`.
  ///
  /// [CSS 2, section 9.5](https://drafts.csswg.org/css2/#floats): "The
  /// border box of a table, a block-level replaced element, or an element
  /// in the normal flow that establishes a new block formatting context
  /// (such as an element with 'overflow' other than 'visible') must not
  /// overlap the margin box of any floats in the same block formatting
  /// context as the element itself. If necessary, implementations should
  /// clear the said element by placing it below any preceding floats, but
  /// may place it adjacent to such floats if there is sufficient space. They
  /// may even make the border box of said element narrower than defined by
  /// section 10.3.3."
  ///
  /// As browsers do: the box goes beside the floats when it fits, an `auto`
  /// width narrowing to the space left (within `min-width` and
  /// `max-width`). Its margins are measured from the containing block's
  /// edges, not from the floats, so a float wider than a margin takes it
  /// up; `auto` margins are 0 there. The used margins it ends up with are
  /// what puts its border box where it goes.
  func resolved(beside band: FloatContext.Band, containingBlockLeft: Double) -> Solution? {
    let containingBlockRight = containingBlockLeft + containingBlock.width
    let borderLeft = max(containingBlockLeft + (margin(style.marginLeft) ?? 0), band.left)
    let borderRight = min(containingBlockRight - (margin(style.marginRight) ?? 0), band.right)
    let available = borderRight - borderLeft
    let fitAvailable = max(0, available - edges.horizontal)
    var content = preferred(style.width, available: fitAvailable) ?? fitAvailable
    if let maximum = maximum(available: fitAvailable), content > maximum {
      content = maximum
    }
    let minimum = minimum(available: fitAvailable) ?? 0
    if content < minimum {
      content = minimum
    }
    let borderWidth = content + edges.horizontal
    guard borderWidth <= available + Self.tolerance else { return nil }
    return Solution(
      content: content,
      marginLeft: borderLeft - containingBlockLeft,
      marginRight: containingBlockRight - borderLeft - borderWidth
    )
  }

  /// How far sums of the same widths in another order may differ.
  static let tolerance = 1e-9
}

extension BlockLayout {
  /// Lays out and places an in-flow box that establishes a block formatting
  /// context, beside or below the floats of the one it is in.
  ///
  /// Its contents do not depend on the floats around it, so it is laid out
  /// once at its full width, and again at each narrower width it is tried
  /// at. Where its margins put it comes first, then clearance (section
  /// 9.5.2, as in ``layoutWithClearance(_:in:flow:floats:)``), then the
  /// first place from there down where it fits beside the floats: each
  /// place to try is where a float ends.
  func layoutAvoidingFloats(
    _ child: Box,
    in containingBlock: ContainingBlock,
    flow: inout BlockFlow,
    floats: inout FloatContext
  ) {
    let position = flow.nextPosition(containingBlockLeft: flow.frame.left + flow.contentOrigin.x)
    var own = FloatContext()
    let laidOut = layout(child, in: containingBlock, at: position, floats: &own)
    let naturalTop = position.top(marginTop: laidOut.marginTop)
    let marginsAboveEnd = position.top(marginTop: CollapsingMargin())
    let clear = child.style.clear.physical(in: containingBlock.direction)
    let isForced = floats.queue.containsFloat(clearedBy: clear)
    if isForced {
      floats.placeQueued(at: marginsAboveEnd)
    }
    var top = naturalTop
    let floatsBottom = floats.clearance(clear)
    let hasClearance = floatsBottom.map { isForced || naturalTop < $0 } ?? false
    if hasClearance, let floatsBottom {
      floats.placeQueued(at: marginsAboveEnd)
      top = floatsBottom
    }
    floats.placeQueued(at: top)
    let (placed, placedTop) = fitting(
      child, laidOut: laidOut, in: containingBlock,
      from: Point(x: position.containingBlockLeft, y: top), floats: floats)
    if hasClearance {
      flow.placeWithClearance(placed, borderTop: placedTop)
    } else {
      flow.place(placed, pushedDown: placedTop - naturalTop)
    }
  }

  /// The box laid out where it fits beside the floats, and its top border
  /// edge, from `start` down: the left edge of the containing block and the
  /// highest the box may go.
  private func fitting(
    _ child: Box,
    laidOut: LaidOutBlock,
    in containingBlock: ContainingBlock,
    from start: Point,
    floats: FloatContext
  ) -> (LaidOutBlock, Double) {
    let edges = BoxEdges(style: child.style, containingBlockWidth: containingBlock.width)
    let rules = BlockWidth(
      box: child, edges: edges, containingBlock: containingBlock, measurer: measurer)
    let containingBlockLeft = start.x
    let right = containingBlockLeft + containingBlock.width
    var top = start.y
    while true {
      let height = laidOut.fragment.borderBox.size.height
      let band = floats.band(top: top, height: height, left: containingBlockLeft, right: right)
      guard band.isShortened else { return (laidOut, top) }
      if let width = rules.resolved(beside: band, containingBlockLeft: containingBlockLeft) {
        var own = FloatContext()
        let narrowed = layout(child, in: containingBlock, at: .origin, floats: &own, width: width)
        let borderBox = narrowed.fragment.borderBox
        let beside = floats.band(
          top: top, height: borderBox.size.height, left: containingBlockLeft, right: right)
        let left = containingBlockLeft + width.marginLeft
        if beside.left <= left + BlockWidth.tolerance,
          left + borderBox.size.width <= beside.right + BlockWidth.tolerance
        {
          return (narrowed, top)
        }
      }
      guard let below = floats.nextBottom(below: top) else { return (laidOut, top) }
      top = below
    }
  }
}
