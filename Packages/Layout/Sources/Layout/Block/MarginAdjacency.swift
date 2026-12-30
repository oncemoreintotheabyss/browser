/// Which of a block container's own margins are adjoining which others,
/// as far as that can be told from the box itself.
///
/// [CSS 2, section 8.3.1](https://drafts.csswg.org/css2/#collapsing-margins):
/// "Two margins are adjoining if and only if:
///
/// - both belong to in-flow block-level boxes that participate in the same
///   block formatting context
/// - no line boxes, no clearance, no padding and no border separate them
///   [...]
/// - both belong to vertically-adjacent box edges, i.e. form one of the
///   following pairs:
///   - top margin of a box and top margin of its first in-flow child
///   - bottom margin of box and top margin of its next in-flow following
///     sibling
///   - bottom margin of a last in-flow child and bottom margin of its parent
///     if the parent has 'auto' computed height
///   - top and bottom margins of a box that does not establish a new block
///     formatting context and that has zero computed 'min-height', zero or
///     'auto' computed 'height', and no in-flow children"
///
/// The second pair, between siblings, always holds and is ``BlockFlow``'s
/// business. The other three are answered here.
struct MarginAdjacency {
  let box: Box
  let edges: BoxEdges
  let height: BlockHeight

  /// The first pair: no top border or padding separates the margins, and the
  /// children are in the same block formatting context as the box.
  var topAdjoinsFirstChild: Bool {
    !box.establishesBlockFormattingContext && edges.border.top == 0 && edges.padding.top == 0
  }

  /// Whether no bottom border or padding separates the last child's bottom
  /// margin from the box's own, and the children are in the same block
  /// formatting context as the box.
  var hasNoBottomEdge: Bool {
    !box.establishesBlockFormattingContext && edges.border.bottom == 0
      && edges.padding.bottom == 0
  }

  /// The third pair: no bottom border or padding separates the margins, the
  /// children are in the same block formatting context as the box, and the
  /// box's height is `auto`.
  ///
  /// `lastChildJoinedTop` is whether the box's top margin collapsed with its
  /// last child's bottom margin, which happens when margins collapse through
  /// every child. Then the third exception of section 8.3.1 applies: "If the
  /// top margin of a box with non-zero computed 'min-height' and 'auto'
  /// computed 'height' collapses with the bottom margin of its last in-flow
  /// child, then the child's bottom margin does not collapse with the
  /// parent's bottom margin."
  func bottomAdjoinsLastChild(lastChildJoinedTop: Bool) -> Bool {
    guard hasNoBottomEdge, height.specified == nil else { return false }
    return height.isMinimumComputedZero || !lastChildJoinedTop
  }

  /// The fourth pair, and what follows from the first and third when margins
  /// collapse through every child: whether the box's own top and bottom
  /// margins are adjoining.
  ///
  /// With no in-flow children (and no line boxes, which would separate the
  /// margins) the fourth pair applies directly. With children, the box's top
  /// margin adjoins its first child's, every child's margins are adjoining
  /// each other, and the last child's bottom margin adjoins the box's, but
  /// only for a height of `auto`: a box with `height: 0` and children does
  /// not qualify under any pair.
  func ownMarginsAdjoin(contents: BlockContents) -> Bool {
    if box.establishesBlockFormattingContext || contents.hasLineBoxes { return false }
    if !height.isMinimumComputedZero || edges.vertical != 0 { return false }
    if !contents.hasInFlowChildren {
      return height.specified == nil || height.isComputedZero
    }
    return height.specified == nil && contents.hasOnlyCollapsedThroughChildren
  }
}
