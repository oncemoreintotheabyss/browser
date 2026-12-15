extension IntrinsicWidths {
  /// A flex container's min-content and max-content widths (CSS Flexible
  /// Box Layout 1, section 9.9.1, in its Web-compatible form): a row puts
  /// its items side by side, so its max-content width is the sum of their
  /// max-content contributions (``flexItemContribution(of:)``) with the
  /// gaps, and its min-content width
  /// that sum of min-content contributions when it is single-line, the
  /// largest one when it wraps; a column's are the largest contributions,
  /// except that a wrapping column's max-content width is that of its lines
  /// (``columnLinesWidth(of:widest:)``).
  func flexContentSizes(of box: Box) -> IntrinsicSizes {
    let axes = FlexAxes(container: box.style)
    let items = box.children.filter(\.isFlexItem).map {
      axes.isMainHorizontal ? flexItemContribution(of: $0) : contribution(of: $0)
    }
    guard !items.isEmpty else { return .zero }
    let largest = IntrinsicSizes(
      minimum: items.map(\.minimum).max() ?? 0, maximum: items.map(\.maximum).max() ?? 0)
    guard axes.isMainHorizontal else {
      let lines = columnLinesWidth(of: box, widest: largest.maximum)
      return IntrinsicSizes(minimum: largest.minimum, maximum: lines ?? largest.maximum)
    }
    var gap = 0.0
    if case .lengthPercentage(let length) = box.style.columnGap, !length.hasPercentage {
      gap = length.resolved(against: 0)
    }
    let gaps = gap * Double(items.count - 1)
    let maximum = items.map(\.maximum).reduce(0, +) + gaps
    let minimum = axes.isMultiLine ? largest.minimum : items.map(\.minimum).reduce(0, +) + gaps
    return IntrinsicSizes(minimum: minimum, maximum: maximum)
  }

  /// The max-content width of a wrapping column whose lines break at a
  /// definite height (or `max-height`), or nil for any other column.
  ///
  /// [Section 9.9.2](https://drafts.csswg.org/css-flexbox-1/#intrinsic-cross-sizes):
  /// "The max-content cross size of a flex container is the sum of the flex
  /// line cross sizes resulting from sizing the flex container under a
  /// cross-axis max-content constraint (using the flex items' max-content
  /// contributions as their hypothetical cross sizes)". The items are
  /// collected into lines as `FlexLayout` does, in a container as wide as
  /// the widest of them, where each one's fit-content width is its
  /// max-content width; a line is as wide as its widest item's max-content
  /// contribution (in which a percentage width counts as `auto`), and the
  /// lines are `column-gap` apart.
  private func columnLinesWidth(of box: Box, widest: Double) -> Double? {
    guard box.style.flexWrap != .noWrap else { return nil }
    let edges = BoxEdges(style: box.style, containingBlockWidth: 0)
    let outside = ContainingBlock(width: 0, height: nil, direction: box.style.direction)
    let height = BlockHeight(style: box.style, edges: edges, containingBlock: outside)
    let layout = FlexLayout(
      blockLayout: BlockLayout(measurer: measurer),
      container: box,
      inside: ContainingBlock(
        width: widest, height: height.forChildren, direction: box.style.direction),
      height: height
    )
    guard layout.lineBreakSpace != nil else { return nil }
    let lines = layout.lines()
    let crossSizes = lines.lines.map { line in
      line.items.map { contribution(of: lines.items[$0].box).maximum }.max() ?? 0
    }
    return crossSizes.reduce(0, +) + layout.lineGap * Double(max(0, crossSizes.count - 1))
  }
}
