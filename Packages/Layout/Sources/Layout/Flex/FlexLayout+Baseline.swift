import StyleOutput

/// Baseline alignment of flex items.
///
/// [CSS Flexible Box Layout 1, section 8.3](https://drafts.csswg.org/css-flexbox-1/#align-items-property),
/// `baseline`: "The flex item participates in baseline alignment: all
/// participating flex items on the line are aligned such that their
/// baselines align, and the item with the largest distance between its
/// baseline and its cross-start margin edge is placed flush against the
/// cross-start edge of the line. If the item does not have a baseline in
/// the necessary axis, then one is synthesized from the flex item's border
/// box."
///
/// `last baseline` is the same from the other side (CSS Box Alignment 3,
/// section 4.2): items align by their last baselines, and the one furthest
/// from its cross-end margin edge to its last baseline is flush against
/// the line's cross end.
extension FlexLayout {
  /// The distance from an item's cross-start margin edge to its baseline,
  /// or nil when it does not take part in baseline alignment: its
  /// `align-self` is not `baseline`, or a cross margin is `auto`, which
  /// takes precedence (section 8.1).
  func baseline(of item: FlexItem) -> Double? {
    guard item.alignment(container: container.style) == .baseline,
      let marginStart = item.crossMargins.start, item.crossMargins.end != nil,
      let fragment = item.fragment
    else { return nil }
    let borderCross = item.crossSize + item.crossEdges(axes)
    let fromBorderTopOrLeft =
      ownBaseline(of: item, fragment.firstBaseline) ?? synthesizedBaseline(borderCross)
    let fromBorderStart =
      axes.isCrossReversed ? borderCross - fromBorderTopOrLeft : fromBorderTopOrLeft
    return marginStart + fromBorderStart
  }

  /// The distance from an item's cross-end margin edge to its last
  /// baseline, or nil when it does not take part in last-baseline
  /// alignment.
  func lastBaseline(of item: FlexItem) -> Double? {
    guard item.alignment(container: container.style) == .lastBaseline,
      let marginEnd = item.crossMargins.end, item.crossMargins.start != nil,
      let fragment = item.fragment
    else { return nil }
    let borderCross = item.crossSize + item.crossEdges(axes)
    let fromBorderTopOrLeft =
      ownBaseline(of: item, fragment.lastBaseline) ?? synthesizedBaseline(borderCross)
    let fromBorderEnd =
      axes.isCrossReversed ? fromBorderTopOrLeft : borderCross - fromBorderTopOrLeft
    return marginEnd + fromBorderEnd
  }

  /// The largest distance from a cross-start margin edge to a baseline
  /// among the items on a line that take part in baseline alignment.
  func lineBaseline(_ line: FlexLine, _ items: [FlexItem]) -> Double? {
    line.items.compactMap { items[$0].baseline }.max()
  }

  /// The largest distance from a cross-end margin edge to a last baseline
  /// among the items on a line that take part in last-baseline alignment.
  func lineLastBaseline(_ line: FlexLine, _ items: [FlexItem]) -> Double? {
    line.items.compactMap { items[$0].lastBaseline }.max()
  }

  /// A line's cross size from its items (section 9.4, step 8): "Collect
  /// all the flex items whose inline-axis is parallel to the main-axis,
  /// whose align-self is baseline, and whose cross-axis margins are both
  /// non-auto. Find the largest of the distances between each item's
  /// baseline and its hypothetical outer cross-start edge, and the largest
  /// of the distances between each item's baseline and its hypothetical
  /// outer cross-end edge, and sum these two values. Among all the items
  /// not collected by the previous step, find the largest outer
  /// hypothetical cross size." Items aligned by their last baselines are a
  /// second such group, measured from the cross end.
  func crossSize(of line: FlexLine, _ items: [FlexItem]) -> Double {
    var largestOuter = 0.0
    var first = (beforeBaseline: 0.0, afterBaseline: 0.0)
    var last = (beforeBaseline: 0.0, afterBaseline: 0.0)
    for index in line.items {
      let item = items[index]
      let outer = item.outerCross(axes)
      if let baseline = item.baseline, isInlineAxisAlongMain(item) {
        first.beforeBaseline = max(first.beforeBaseline, baseline)
        first.afterBaseline = max(first.afterBaseline, outer - baseline)
      } else if let baseline = item.lastBaseline, isInlineAxisAlongMain(item) {
        last.afterBaseline = max(last.afterBaseline, baseline)
        last.beforeBaseline = max(last.beforeBaseline, outer - baseline)
      } else {
        largestOuter = max(largestOuter, outer)
      }
    }
    let firstGroup = first.beforeBaseline + first.afterBaseline
    let lastGroup = last.beforeBaseline + last.afterBaseline
    return max(largestOuter, firstGroup, lastGroup)
  }

  /// Whether an item's inline axis is the container's main axis: only a
  /// horizontal item's is horizontal.
  private func isInlineAxisAlongMain(_ item: FlexItem) -> Bool {
    (item.box.style.writingMode == .horizontalTopToBottom) == axes.isMainHorizontal
  }

  /// An item's own baseline across the line, `baseline` down from its top
  /// border edge: its first or last line box's, when the cross axis is
  /// vertical and the item is written horizontally. A box with layout
  /// containment "is treated as having no baseline" (CSS Containment 2,
  /// section 3.3).
  private func ownBaseline(of item: FlexItem, _ baseline: Double?) -> Double? {
    guard axes.isMainHorizontal, isInlineAxisAlongMain(item), !item.box.style.containsLayout
    else { return nil }
    return baseline
  }

  /// A baseline synthesized from the border box, from its top or left
  /// edge (CSS Box Alignment 3, section 9.1): the alphabetic baseline is
  /// the line-under edge, the bottom across a row and, as in a vertical
  /// writing mode, the left across a column.
  private func synthesizedBaseline(_ borderCross: Double) -> Double {
    axes.isMainHorizontal ? borderCross : 0
  }
}
