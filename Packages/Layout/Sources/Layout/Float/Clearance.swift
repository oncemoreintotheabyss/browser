extension BlockLayout {
  /// Lays out and places an in-flow block with `clear` other than `none`,
  /// with clearance if it needs it. Answers false, having done nothing,
  /// when there is no float for it to clear.
  ///
  /// [CSS 2, section 9.5.2](https://drafts.csswg.org/css2/#flow-control):
  /// "Computing the clearance of an element on which 'clear' is set is done
  /// by first determining the hypothetical position of the element's top
  /// border edge. This position is where the actual top border edge would
  /// have been if the element's 'clear' property had been 'none'. If this
  /// hypothetical position of the element's top border edge is not past the
  /// relevant floats, then clearance is introduced, and margins collapse
  /// according to the rules in 8.3.1. Then the amount of clearance is set
  /// to the greater of:
  ///
  /// 1. The amount necessary to place the border edge of the block even
  ///    with the bottom outer edge of the lowest float that is to be
  ///    cleared.
  /// 2. The amount necessary to place the top border edge of the block at
  ///    its hypothetical position."
  ///
  /// With clearance the hypothetical position is above the floats, so the
  /// greater of the two puts the top border edge at the bottom of the
  /// lowest float cleared.
  ///
  /// A float waiting for the margins above it to settle (see ``FloatQueue``)
  /// would move down with them if they collapsed with the block's own, and
  /// the block could then never get past it. So such a float on a side the
  /// block clears is placed first, where the margins above the block end,
  /// and the block gets clearance whatever its hypothetical position, as
  /// browsers do.
  func layoutWithClearance(
    _ child: Box,
    in containingBlock: ContainingBlock,
    flow: inout BlockFlow,
    floats: inout FloatContext
  ) -> Bool {
    let clear = child.style.clear.physical(in: containingBlock.direction)
    let position = flow.nextPosition(containingBlockLeft: flow.frame.left + flow.contentOrigin.x)
    let marginsAboveEnd = position.top(marginTop: CollapsingMargin())
    let isForced = floats.queue.containsFloat(clearedBy: clear)
    if isForced {
      floats.placeQueued(at: marginsAboveEnd)
    }
    guard let floatsBottom = floats.clearance(clear) else { return false }
    var hypotheticalFloats = floats
    let hypothetical = layout(
      child, in: containingBlock, at: position, floats: &hypotheticalFloats)
    guard isForced || position.top(marginTop: hypothetical.marginTop) < floatsBottom else {
      floats = hypotheticalFloats
      place(hypothetical, at: position, in: &flow, floats: &floats)
      return true
    }
    floats.placeQueued(at: marginsAboveEnd)
    // The block's top margin, and the margins that collapse with it, now
    // sit right above its top border edge.
    let cleared = FlowPosition(
      containingBlockLeft: position.containingBlockLeft,
      above: floatsBottom - hypothetical.marginTop.resolved
    )
    flow.placeWithClearance(
      layout(child, in: containingBlock, at: cleared, floats: &floats),
      borderTop: floatsBottom
    )
    return true
  }
}
