import DisplayList
import StyleOutput

/// One flex item while its container lays it out: its box, padding and
/// border, margins (nil for `auto`), and its sizes on the main and cross
/// axes. Sizes are of the content box; "outer" ones add padding, border,
/// and margins, `auto` margins counting as 0.
///
/// [CSS Flexible Box Layout 1, section 9](https://drafts.csswg.org/css-flexbox-1/#layout-algorithm)
struct FlexItem {
  var box: Box
  let edges: BoxEdges
  /// Margins at the main start and end, and the cross start and end: on a
  /// reversed axis the start is the bottom or right margin, since items
  /// are placed from the start and flipped afterwards.
  let mainMargins: (start: Double?, end: Double?)
  let crossMargins: (start: Double?, end: Double?)

  var flexBaseSize = 0.0
  var hypotheticalMainSize = 0.0
  var minimumMainSize = 0.0
  var maximumMainSize = Double.infinity
  /// The main size while flexible lengths are resolved, then the used one.
  var targetMainSize = 0.0
  var isFrozen = false

  /// The used cross size, once known.
  var crossSize = 0.0
  /// Whether the cross size was stretched to the line.
  var isStretched = false
  /// The distance from the cross-start margin edge to the baseline, for an
  /// item that takes part in baseline alignment, once it is laid out.
  var baseline: Double?
  /// The distance from the cross-end margin edge to the last baseline, for
  /// an item that takes part in last-baseline alignment, once it is laid out.
  var lastBaseline: Double?

  /// The laid-out item, its border box at the origin until it is placed.
  var fragment: BoxFragment?
  var relativeOffset = Point.zero

  init(box: Box, axes: FlexAxes, containingBlockWidth: Double) {
    self.box = box
    edges = BoxEdges(style: box.style, containingBlockWidth: containingBlockWidth)
    let style = box.style
    func margin(_ value: LengthPercentageOrAuto) -> Double? {
      value.lengthPercentage?.resolved(against: containingBlockWidth)
    }
    let horizontal = (start: margin(style.marginLeft), end: margin(style.marginRight))
    let vertical = (start: margin(style.marginTop), end: margin(style.marginBottom))
    let main = axes.isMainHorizontal ? horizontal : vertical
    let cross = axes.isMainHorizontal ? vertical : horizontal
    mainMargins = axes.isMainReversed ? (main.end, main.start) : main
    crossMargins = axes.isCrossReversed ? (cross.end, cross.start) : cross
  }

  /// Padding and border on the main axis and on the cross axis.
  func mainEdges(_ axes: FlexAxes) -> Double {
    axes.isMainHorizontal ? edges.horizontal : edges.vertical
  }
  func crossEdges(_ axes: FlexAxes) -> Double {
    axes.isMainHorizontal ? edges.vertical : edges.horizontal
  }

  /// Margins on each axis, `auto` as 0.
  var mainMarginSum: Double { (mainMargins.start ?? 0) + (mainMargins.end ?? 0) }
  var crossMarginSum: Double { (crossMargins.start ?? 0) + (crossMargins.end ?? 0) }

  /// A main size with padding, border, and margins.
  func outerMain(_ size: Double, _ axes: FlexAxes) -> Double {
    size + mainEdges(axes) + mainMarginSum
  }

  func outerCross(_ axes: FlexAxes) -> Double { crossSize + crossEdges(axes) + crossMarginSum }

  /// A main size within `min-` and `max-` on the main axis.
  func clamped(_ size: Double) -> Double {
    max(minimumMainSize, min(size, maximumMainSize))
  }

  /// `align-self`, with `auto` the container's `align-items` and `normal`
  /// as `stretch` (CSS Box Alignment 3, section 6.1).
  func alignment(container: ComputedStyle) -> ItemAlignmentKeyword {
    let resolved = resolvedAlignSelf(container: container).keyword
    return resolved == .normal ? .stretch : resolved
  }

  /// Whether `align-self` is `safe`, which aligns an item that overflows
  /// its line at the start (CSS Box Alignment 3, section 4.4).
  func isSafelyAligned(container: ComputedStyle) -> Bool {
    resolvedAlignSelf(container: container).overflow == .safe
  }

  private func resolvedAlignSelf(container: ComputedStyle) -> ItemAlignment {
    box.style.alignSelf.keyword == .auto ? container.alignItems : box.style.alignSelf
  }
}
