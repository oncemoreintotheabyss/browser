/// What laying out the inside of a block container comes to, before the
/// container's own height and margins are settled.
struct BlockContents: Sendable {
  /// The fragments of the contents, placed relative to the container's
  /// border box.
  var fragments: [Fragment] = []

  /// The distance from the top content edge to the bottom border edge of
  /// the last child that margins did not collapse through, or to the bottom
  /// of the last line box.
  var height = 0.0

  /// The children's margins that collapse with the container's top margin.
  var escapedTop = CollapsingMargin()

  /// The margins below `height` that adjoin the last child's bottom margin.
  var trailing = CollapsingMargin()

  /// Whether there is at least one in-flow block-level child.
  var hasInFlowChildren = false

  /// Whether margins collapse through every in-flow block-level child.
  var hasOnlyCollapsedThroughChildren = true

  /// Whether the container holds line boxes.
  var hasLineBoxes = false

  /// For a box that establishes a block formatting context, the distance
  /// from its top content edge to the bottom margin edge of the lowest float
  /// in it, or nil when it has none.
  var floatsBottom: Double?

  /// A table's baseline, its first row's, down from the top of its border
  /// box; nil for everything else.
  var tableBaseline: Double?

  /// A table's collapsed borders, as `BoxFragment.collapsedBorders` has them.
  var collapsedBorders: [CollapsedBorderPiece]?
}
