/// Where a block-level box goes in its block formatting context, as far as
/// its parent knows before laying it out.
///
/// Positions are in the block formatting context's coordinates (see
/// ``FloatContext``). The box's top border edge is not known yet, because
/// its top margin may collapse with margins inside it; what is known is
/// where the margins above it start and which margins it adjoins. Section
/// 8.3.1 then puts its top border edge at `above` plus the collapsed margin
/// of all of them together.
struct FlowPosition: Hashable, Sendable {
  /// The left edge of the containing block's content box.
  var containingBlockLeft: Double

  /// The bottom of the last thing above the box that margins do not
  /// collapse through: where the margins adjoining its top margin start.
  var above: Double

  /// The margins adjoining the box's top margin, not counting its own or
  /// those of its children.
  var adjoining = CollapsingMargin()

  /// Whether the box's top margin collapses with its container's top
  /// margin, so that where its top border edge goes is not settled by
  /// anything above it in the container.
  var joinsContainerTop = false

  /// The position of the root of a block formatting context in its own
  /// coordinates.
  static let origin = Self(containingBlockLeft: 0, above: 0)

  /// The box's top border edge, when the margins that collapse with its
  /// top margin (its own included) are `marginTop`.
  func top(marginTop: CollapsingMargin) -> Double {
    var margins = adjoining
    margins.include(marginTop)
    return above + margins.resolved
  }

  /// The frame of a box at this position whose own top margin is
  /// `marginTop` and whose used left margin is `marginLeft`.
  func frame(marginTop: Double, marginLeft: Double) -> BlockFrame {
    var margins = adjoining
    margins.include(marginTop)
    return BlockFrame(
      left: containingBlockLeft + marginLeft,
      above: above,
      adjoining: margins,
      joinsContainerTop: joinsContainerTop
    )
  }
}

/// Where a block container's border box is in its block formatting context,
/// as its children see it.
struct BlockFrame: Hashable, Sendable {
  /// The left edge of the border box.
  var left: Double

  /// Where the margins adjoining the box's top margin start.
  var above: Double

  /// The margins adjoining the box's top margin, its own included.
  var adjoining: CollapsingMargin

  /// Whether the box's top margin collapses with its container's top
  /// margin (see ``FlowPosition/joinsContainerTop``).
  var joinsContainerTop = false

  /// The top border edge if no child's margin collapses with the box's top
  /// margin.
  var top: Double { above + adjoining.resolved }

  /// The frame of the box that establishes a block formatting context, in
  /// that context's coordinates.
  static let formattingContextRoot = Self(left: 0, above: 0, adjoining: CollapsingMargin())
}
