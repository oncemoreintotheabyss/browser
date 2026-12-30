import StyleOutput

extension FlexLayout {
  /// Lays each item out at its main size, then works out each line's cross
  /// size (section 9.4, steps 7 to 11): from its items' outer cross sizes
  /// and baselines (`crossSize(of:_:)`), or the container's cross size for a single line when that is
  /// definite, with `align-content: stretch` (and `normal`) sharing what a
  /// definite cross size leaves among the lines. Items that stretch are
  /// laid out again at the line's cross size.
  func lineCrossSizes(lines: [FlexLine], items: inout [FlexItem]) -> [Double] {
    for index in items.indices {
      layOut(&items[index], crossSize: axes.isMainHorizontal ? nil : items[index].crossSize)
      items[index].baseline = baseline(of: items[index])
      items[index].lastBaseline = lastBaseline(of: items[index])
    }
    var sizes = lines.map { crossSize(of: $0, items) }
    if let crossSpace {
      if !axes.isMultiLine, !sizes.isEmpty {
        sizes[0] = crossSpace
      } else if [.normal, .stretch].contains(container.style.alignContent.keyword),
        !sizes.isEmpty
      {
        let used = sizes.reduce(0, +) + lineGap * Double(sizes.count - 1)
        let extra = (crossSpace - used) / Double(sizes.count)
        if extra > 0 { sizes = sizes.map { $0 + extra } }
      }
    }
    for (line, size) in zip(lines, sizes) {
      for index in line.items where stretches(items[index]) {
        let cross = size - items[index].crossMarginSum - items[index].crossEdges(axes)
        items[index].isStretched = true
        layOut(&items[index], crossSize: clampedCross(items[index], max(0, cross)))
      }
    }
    return sizes
  }

  /// An item's cross size when it is known before lines are (section 9.8,
  /// rule 1): "If a single-line flex container has a definite cross size,
  /// the outer cross size of any stretched flex items is the flex
  /// container's inner cross size (clamped to the flex item's min and max
  /// cross size) and is considered definite."
  func definiteStretchedCrossSize(of item: FlexItem) -> Double? {
    guard !axes.isMultiLine, let crossSpace, stretches(item) else { return nil }
    return clampedCross(item, max(0, crossSpace - item.crossMarginSum - item.crossEdges(axes)))
  }

  /// Whether an item stretches to its line: a cross size of `stretch`,
  /// whatever its alignment and margins, or `align-self: stretch` (or
  /// `normal`), an `auto` cross size, and no `auto` cross margin.
  private func stretches(_ item: FlexItem) -> Bool {
    let crossSize = axes.isMainHorizontal ? item.box.style.height : item.box.style.width
    if crossSize == .stretch { return true }
    return item.alignment(container: container.style) == .stretch && crossSize == .auto
      && item.crossMargins.start != nil && item.crossMargins.end != nil
  }

  /// A cross size within the item's `min-` and `max-` lengths on that axis.
  private func clampedCross(_ item: FlexItem, _ size: Double) -> Double {
    let style = item.box.style
    let basis = axes.isMainHorizontal ? inside.height : inside.width
    let edges = item.crossEdges(axes)
    func length(_ limit: PreferredSize) -> Double? {
      if limit == .stretch { return basis.map { max(0, $0 - item.crossMarginSum - edges) } }
      guard let value = limit.lengthPercentage, !(value.hasPercentage && basis == nil) else {
        return nil
      }
      let size = value.resolved(against: basis ?? 0)
      return max(0, style.boxSizing == .borderBox ? size - edges : size)
    }
    let minimum = length(axes.isMainHorizontal ? style.minHeight : style.minWidth) ?? 0
    let maximum =
      length(PreferredSize(axes.isMainHorizontal ? style.maxHeight : style.maxWidth))
      ?? .infinity
    return max(minimum, min(size, maximum))
  }

  /// Lays an item out at its target main size and, when given, its cross
  /// size; a row item without one takes the height its contents need, and
  /// a replaced column item of `auto` width the width its ratio gives.
  private func layOut(_ item: inout FlexItem, crossSize: Double?) {
    let width = axes.isMainHorizontal ? item.targetMainSize : (crossSize ?? item.crossSize)
    let height = axes.isMainHorizontal ? crossSize : item.targetMainSize
    let ratioWidth =
      !axes.isMainHorizontal && !item.isStretched && item.box.replaced != nil
      && item.box.style.width == .auto
    let (fragment, offset) = laidOut(item, width: width, height: height, ratioWidth: ratioWidth)
    item.fragment = fragment
    item.relativeOffset = offset
    let border = fragment.borderBox.size
    item.crossSize =
      axes.isMainHorizontal
      ? border.height - item.edges.vertical : border.width - item.edges.horizontal
  }
}
