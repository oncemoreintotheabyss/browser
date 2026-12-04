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
/// Positions here are measured down from the top content edge of the
/// container.
struct BlockFlow {
  /// Whether the container's own top margin adjoins its first child's:
  /// section 8.3.1's pair "top margin of a box and top margin of its first
  /// in-flow child", when no border, padding, or new formatting context
  /// separates them.
  let topAdjoinsFirstChild: Bool

  /// Where the container's content box starts inside its border box.
  let contentOrigin: Point

  /// The placed children.
  private(set) var fragments: [Fragment] = []

  /// The bottom border edge of the last child that margins did not collapse
  /// through, or 0 when there is none yet.
  private(set) var cursor = 0.0

  /// The adjoining margins gathered below `cursor` and not yet turned into
  /// space.
  private(set) var pending = CollapsingMargin()

  /// True until a child is placed that margins do not collapse through.
  private(set) var hasOnlyCollapsedThroughChildren = true

  init(topAdjoinsFirstChild: Bool, contentOrigin: Point) {
    self.topAdjoinsFirstChild = topAdjoinsFirstChild
    self.contentOrigin = contentOrigin
  }

  /// Whether the margins in `pending` are adjoining the container's own top
  /// margin: nothing has been placed below which they could turn into
  /// space, and nothing separates them from the container's top margin.
  private var pendingJoinsContainerTop: Bool {
    hasOnlyCollapsedThroughChildren && topAdjoinsFirstChild
  }

  /// The margins that collapse with the container's top margin: those of
  /// its first child, and of everything they are adjoining in turn.
  private(set) var escapedTop = CollapsingMargin()

  /// The margins left below the last child, adjoining its bottom margin.
  /// Empty when they have already joined the container's top margin.
  var trailing: CollapsingMargin {
    pendingJoinsContainerTop ? CollapsingMargin() : pending
  }

  /// Places the next child below the ones before it.
  mutating func place(_ child: LaidOutBlock) {
    let top = child.collapsesThrough ? placeCollapsedThrough(child) : placeSolid(child)
    var fragment = child.fragment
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
  private mutating func placeSolid(_ child: LaidOutBlock) -> Double {
    pending.include(child.marginTop)
    if pendingJoinsContainerTop {
      // The collapsed margin belongs above the container, not inside it.
      escapedTop = pending
    } else {
      cursor += pending.resolved
    }
    let top = cursor
    cursor += child.fragment.borderBox.size.height
    pending = child.marginBottom
    hasOnlyCollapsedThroughChildren = false
    return top
  }
}
