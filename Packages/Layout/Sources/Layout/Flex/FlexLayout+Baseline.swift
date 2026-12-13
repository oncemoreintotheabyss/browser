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
    let fromBorderTopOrLeft = ownBaseline(of: item, fragment) ?? synthesizedBaseline(borderCross)
    let fromBorderStart =
      axes.isCrossReversed ? borderCross - fromBorderTopOrLeft : fromBorderTopOrLeft
    return marginStart + fromBorderStart
  }

  /// The largest distance from a cross-start margin edge to a baseline
  /// among the items on a line that take part in baseline alignment.
  func lineBaseline(_ line: FlexLine, _ items: [FlexItem]) -> Double? {
    line.items.compactMap { items[$0].baseline }.max()
  }

  /// A line's cross size from its items (section 9.4, step 8): "Collect
  /// all the flex items whose inline-axis is parallel to the main-axis,
  /// whose align-self is baseline, and whose cross-axis margins are both
  /// non-auto. Find the largest of the distances between each item's
  /// baseline and its hypothetical outer cross-start edge, and the largest
  /// of the distances between each item's baseline and its hypothetical
  /// outer cross-end edge, and sum these two values. Among all the items
  /// not collected by the previous step, find the largest outer
  /// hypothetical cross size."
  func crossSize(of line: FlexLine, _ items: [FlexItem]) -> Double {
    var largestOuter = 0.0
    var aboveBaseline = 0.0
    var belowBaseline = 0.0
    for index in line.items {
      let item = items[index]
      let outer = item.outerCross(axes)
      guard let baseline = item.baseline, isInlineAxisAlongMain(item) else {
        largestOuter = max(largestOuter, outer)
        continue
      }
      aboveBaseline = max(aboveBaseline, baseline)
      belowBaseline = max(belowBaseline, outer - baseline)
    }
    return max(largestOuter, aboveBaseline + belowBaseline)
  }

  /// Whether an item's inline axis is the container's main axis: only a
  /// horizontal item's is horizontal.
  private func isInlineAxisAlongMain(_ item: FlexItem) -> Bool {
    (item.box.style.writingMode == .horizontalTopToBottom) == axes.isMainHorizontal
  }

  /// An item's own first baseline across the line, down from its top
  /// border edge: its first line box's, when the cross axis is vertical
  /// and the item is written horizontally. A box with layout containment
  /// "is treated as having no baseline" (CSS Containment 2, section 3.3).
  private func ownBaseline(of item: FlexItem, _ fragment: BoxFragment) -> Double? {
    guard axes.isMainHorizontal, isInlineAxisAlongMain(item), !item.box.style.containsLayout
    else { return nil }
    return fragment.firstBaseline
  }

  /// A baseline synthesized from the border box, from its top or left
  /// edge (CSS Box Alignment 3, section 9.1): the alphabetic baseline is
  /// the line-under edge, the bottom across a row and, as in a vertical
  /// writing mode, the left across a column.
  private func synthesizedBaseline(_ borderCross: Double) -> Double {
    axes.isMainHorizontal ? borderCross : 0
  }
}
