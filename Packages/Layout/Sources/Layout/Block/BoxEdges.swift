import StyleOutput

/// The used border widths and padding of a box.
struct BoxEdges: Hashable, Sendable {
  var border: EdgeSizes
  var padding: EdgeSizes

  /// Border and padding together, on the left and right.
  var horizontal: Double { border.horizontal + padding.horizontal }

  /// Border and padding together, on the top and bottom.
  var vertical: Double { border.vertical + padding.vertical }

  /// Resolves a box's border and padding.
  ///
  /// Percentages on padding refer to the width of the containing block, on
  /// all four sides
  /// ([CSS 2, section 8.4](https://drafts.csswg.org/css2/#padding-properties)).
  /// Border widths are already absolute in the computed style.
  init(style: ComputedStyle, containingBlockWidth: Double) {
    border = EdgeSizes(
      top: style.borderTopWidth,
      right: style.borderRightWidth,
      bottom: style.borderBottomWidth,
      left: style.borderLeftWidth
    )
    padding = EdgeSizes(
      top: max(0, style.paddingTop.resolved(against: containingBlockWidth)),
      right: max(0, style.paddingRight.resolved(against: containingBlockWidth)),
      bottom: max(0, style.paddingBottom.resolved(against: containingBlockWidth)),
      left: max(0, style.paddingLeft.resolved(against: containingBlockWidth))
    )
  }
}
