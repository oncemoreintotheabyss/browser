import DisplayList

/// A block-level box that has been sized and whose contents are placed, but
/// which its parent has not placed yet.
struct LaidOutBlock: Sendable {
  /// The box's fragment. Its border box is at `x` = the used left margin and
  /// `y` = 0 until ``BlockFlow`` moves it.
  var fragment: BoxFragment

  /// The margins adjoining the box's top margin, its own included: together
  /// they are the collapsed margin above its top border edge.
  var marginTop: CollapsingMargin

  /// The margins adjoining the box's bottom margin, its own included.
  var marginBottom: CollapsingMargin

  /// Whether the box's top and bottom margins are adjoining, so that margins
  /// collapse through it.
  var collapsesThrough: Bool

  /// The height of the box's contents, whatever its own height.
  var contentHeight = 0.0

  /// How far relative positioning moves the fragment once it is placed.
  var relativeOffset = Point.zero
}

/// Stacks the block-level children of one block container, collapsing their
/// vertical margins.
///
/// [CSS 2, section 9.4.1](https://drafts.csswg.org/css2/#block-formatting):
/// "boxes are laid out one after the other, vertically, beginning at the top
/// of a containing block. The vertical distance between two sibling boxes is
/// determined by the 'margin' properties. Vertical margins between adjacent
/// block-level boxes in a block formatting context collapse."
///
/// Which margins collapse is
/// [section 8.3.1](https://drafts.csswg.org/css2/#collapsing-margins).
/// Positions of children are measured down from the top content edge of the
/// container. The flow also keeps track of where that edge is in the block
/// formatting context, which floats and clearance need: it is known from the
/// start when the container's top margin does not adjoin its first child's,
/// and otherwise once the first child that margins do not collapse through
/// settles where the collapsed margin ends.
struct BlockFlow {
  /// Whether the container's own top margin adjoins its first child's:
  /// section 8.3.1's pair "top margin of a box and top margin of its first
  /// in-flow child", when no border, padding, or new formatting context
  /// separates them.
  let topAdjoinsFirstChild: Bool

  /// Where the container's content box starts inside its border box.
  let contentOrigin: Point

  /// Where the container is in the block formatting context.
  let frame: BlockFrame

  /// Whether the children placed now come after the clamp point of a
  /// line-clamp container that was in an earlier one.
  var isPastClampPoint = false

  /// The placed children. Only ``ProvisionalFloats`` changes them from
  /// outside.
  var fragments: [Fragment] = []

  /// The bottom border edge of the last child that margins did not collapse
  /// through, or 0 when there is none yet.
  private(set) var cursor = 0.0

  /// The adjoining margins gathered below `cursor` and not yet turned into
  /// space.
  private(set) var pending = CollapsingMargin()

  /// True until a child is placed that margins do not collapse through.
  private(set) var hasOnlyCollapsedThroughChildren = true

  /// The container's top border edge in the block formatting context, once
  /// it is known.
  private(set) var containerTop: Double?

  /// The floats among the children, with where they go in `fragments`.
  private var floats: [(slot: Int, float: LaidOutFloat)] = []

  init(topAdjoinsFirstChild: Bool, contentOrigin: Point, frame: BlockFrame) {
    self.topAdjoinsFirstChild = topAdjoinsFirstChild
    self.contentOrigin = contentOrigin
    self.frame = frame
    if !topAdjoinsFirstChild {
      containerTop = frame.top
    }
  }

  /// Whether the margins in `pending` are adjoining the container's own top
  /// margin: nothing has been placed below which they could turn into
  /// space, and nothing separates them from the container's top margin.
  private var pendingJoinsContainerTop: Bool {
    hasOnlyCollapsedThroughChildren && topAdjoinsFirstChild
  }

  /// Whether where the next content goes is still unsettled because the
  /// margins gathered so far collapse with the container's top margin, and
  /// so may still grow with margins further down.
  var isAtUnsettledTop: Bool { pendingJoinsContainerTop }

  /// The margins that collapse with the container's top margin: those of
  /// its first child, and of everything they are adjoining in turn.
  private(set) var escapedTop = CollapsingMargin()

  /// The margins left below the last child, adjoining its bottom margin.
  /// Empty when they have already joined the container's top margin.
  var trailing: CollapsingMargin {
    pendingJoinsContainerTop ? CollapsingMargin() : pending
  }

  /// The container's top content edge in the block formatting context: the
  /// top border edge as far as it is known.
  var contentTop: Double {
    (containerTop ?? frame.top) + contentOrigin.y
  }

  /// Where the next in-flow child goes, with `containingBlockLeft` the
  /// left edge of the container's content box.
  func nextPosition(containingBlockLeft: Double) -> FlowPosition {
    guard pendingJoinsContainerTop else {
      return FlowPosition(
        containingBlockLeft: containingBlockLeft,
        above: contentTop + cursor,
        adjoining: pending
      )
    }
    var adjoining = frame.adjoining
    adjoining.include(pending)
    return FlowPosition(
      containingBlockLeft: containingBlockLeft,
      above: frame.above,
      adjoining: adjoining,
      joinsContainerTop: true
    )
  }

  /// Where the next content would go if no more margins came: the top of
  /// the margins gathered so far, collapsed, in the block formatting context.
  var endPosition: Double {
    nextPosition(containingBlockLeft: 0).top(marginTop: CollapsingMargin())
  }

  /// Places the next child below the ones before it, `pushedDown` lower
  /// than its margins put it.
  mutating func place(_ child: LaidOutBlock, pushedDown: Double = 0) {
    let top =
      child.collapsesThrough
      ? placeCollapsedThrough(child) : placeSolid(child, pushedDown: pushedDown)
    append(child, top: top)
  }

  /// Places a child with clearance: its top border edge is at `borderTop`
  /// in the block formatting context, and its top margin collapses with
  /// nothing above it.
  ///
  /// [Section 8.3.1](https://drafts.csswg.org/css2/#collapsing-margins):
  /// margins are adjoining only if "no line boxes, no clearance, no padding
  /// and no border separate them". So the margins pending above the child
  /// collapse among themselves, and with the container's top margin if they
  /// adjoin it, and the child's do not join them. A child whose margins
  /// collapse through it is placed like one with a bottom border: what is
  /// below it does not collapse with what is above.
  mutating func placeWithClearance(_ child: LaidOutBlock, borderTop: Double) {
    if pendingJoinsContainerTop {
      escapedTop = pending
      containerTop = endPosition
    }
    let top = borderTop - contentTop
    cursor = top + child.fragment.borderBox.size.height
    pending = child.marginBottom
    hasOnlyCollapsedThroughChildren = false
    append(child, top: top)
  }

  /// Keeps a float's place among the children. Where it goes is known once
  /// it is placed in the float context.
  mutating func add(_ float: LaidOutFloat) {
    var float = float
    if isPastClampPoint { float.block.fragment.isSuppressed = true }
    floats.append((fragments.count, float))
  }

  /// Settles the container's top border edge if no child did, and puts the
  /// floats among the children, where the float context placed them.
  ///
  /// A float still waiting in the queue goes where it would with nothing
  /// in its way, and `floatContext` notes that (see ``ProvisionalFloats``).
  mutating func finish(floatContext: inout FloatContext) {
    if containerTop == nil {
      containerTop = endPosition
    }
    let origin = Point(x: frame.left, y: containerTop ?? 0)
    for (slot, float) in floats.reversed() {
      if floatContext.placements[float.node] == nil {
        floatContext.provisional[float.node] = float.provisionalOrigin(containerTop: origin.y)
      }
      fragments.insert(.box(float.fragment(in: floatContext, containerOrigin: origin)), at: slot)
    }
    floats = []
  }

  private mutating func append(_ child: LaidOutBlock, top: Double) {
    var fragment = child.fragment
    if isPastClampPoint { fragment.isSuppressed = true }
    fragment.borderBox.origin.x += contentOrigin.x + child.relativeOffset.x
    fragment.borderBox.origin.y = contentOrigin.y + top + child.relativeOffset.y
    fragments.append(.box(fragment))
  }

  /// Places a child whose own top and bottom margins are adjoining, and
  /// answers where its top border edge is.
  ///
  /// Section 8.3.1: "If the element's margins are collapsed with its
  /// parent's top margin, the top border edge of the box is defined to be
  /// the same as the parent's. Otherwise, either the element's parent is not
  /// taking part in the margin collapsing, or only the parent's bottom
  /// margin is involved. The position of the element's top border edge is
  /// the same as it would have been if the element had a non-zero bottom
  /// border."
  ///
  /// With a bottom border the child's top margin would still collapse with
  /// what is pending, and its bottom margin would not.
  private mutating func placeCollapsedThrough(_ child: LaidOutBlock) -> Double {
    var above = pending
    above.include(child.marginTop)
    let top = pendingJoinsContainerTop ? 0 : cursor + above.resolved
    pending.include(child.marginTop)
    pending.include(child.marginBottom)
    if pendingJoinsContainerTop {
      escapedTop = pending
    }
    return top
  }

  /// Places a child that margins do not collapse through, and answers where
  /// its top border edge is.
  private mutating func placeSolid(_ child: LaidOutBlock, pushedDown: Double) -> Double {
    pending.include(child.marginTop)
    if pendingJoinsContainerTop {
      // The collapsed margin belongs above the container, not inside it,
      // and where it ends is where the container's top border edge is.
      escapedTop = pending
      containerTop = endPosition
    } else {
      cursor += pending.resolved
    }
    let top = cursor + pushedDown
    cursor = top + child.fragment.borderBox.size.height
    pending = child.marginBottom
    hasOnlyCollapsedThroughChildren = false
    return top
  }
}
