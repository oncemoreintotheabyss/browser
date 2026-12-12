extension IntrinsicWidths {
  /// A flex container's min-content and max-content widths (CSS Flexible
  /// Box Layout 1, section 9.9.1, in its simple form): a row puts its
  /// items side by side, so its max-content width is the sum of their
  /// max-content contributions with the gaps, and its min-content width
  /// that sum of min-content contributions when it is single-line, the
  /// largest one when it wraps; a column's are the largest contributions.
  func flexContentSizes(of box: Box) -> IntrinsicSizes {
    let items = box.children.filter(\.isFlexItem).map(contribution)
    guard !items.isEmpty else { return .zero }
    let axes = FlexAxes(container: box.style)
    let largest = IntrinsicSizes(
      minimum: items.map(\.minimum).max() ?? 0, maximum: items.map(\.maximum).max() ?? 0)
    guard axes.isMainHorizontal else { return largest }
    var gap = 0.0
    if case .lengthPercentage(let length) = box.style.columnGap, !length.hasPercentage {
      gap = length.resolved(against: 0)
    }
    let gaps = gap * Double(items.count - 1)
    let maximum = items.map(\.maximum).reduce(0, +) + gaps
    let minimum = axes.isMultiLine ? largest.minimum : items.map(\.minimum).reduce(0, +) + gaps
    return IntrinsicSizes(minimum: minimum, maximum: maximum)
  }
}
