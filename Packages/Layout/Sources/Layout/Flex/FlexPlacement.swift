import DisplayList
import StyleOutput

/// Places laid-out flex items: along the main axis by auto margins and
/// `justify-content` (section 9.5), across by auto margins and `align-self`
/// (section 9.6), lines by `align-content`, and the whole flipped for
/// reversed axes.
struct FlexPlacement {
  let layout: FlexLayout
  let lines: [FlexLine]
  /// The container's inner main size.
  let mainSize: Double
  let crossSizes: [Double]

  private var axes: FlexAxes { layout.axes }
  private var style: ComputedStyle { layout.container.style }

  /// The items' fragments, placed in the container's border box, and the
  /// content height.
  func place(_ items: inout [FlexItem], contentOrigin: Point) -> BlockContents {
    let linesSize = crossSizes.reduce(0, +) + layout.lineGap * Double(max(0, crossSizes.count - 1))
    let crossSize = layout.crossSpace ?? linesSize
    let (lineStart, lineBetween) = ContentPlacement(
      value: style.alignContent, free: crossSize - linesSize, count: crossSizes.count,
      isFlexEnd: ContentPlacement.isFlexEnd(style.alignContent, reversed: isWrapReverse, axes: axes)
    ).offsets
    var cross = lineStart
    var contents = BlockContents()
    for (line, lineCross) in zip(lines, crossSizes) {
      let mains = mainPositions(line, items, mainSize: mainSize)
      let lineBaselines = (
        first: layout.lineBaseline(line, items), last: layout.lineLastBaseline(line, items)
      )
      for (index, main) in zip(line.items, mains) {
        let item = items[index]
        let mainBorder = item.targetMainSize + item.mainEdges(axes)
        let crossBorder = item.crossSize + item.crossEdges(axes)
        let crossPosition =
          cross + crossOffset(item, lineCross: lineCross, lineBaselines: lineBaselines)
        let physicalMain = axes.isMainReversed ? mainSize - main - mainBorder : main
        let physicalCross =
          axes.isCrossReversed ? crossSize - crossPosition - crossBorder : crossPosition
        guard var fragment = item.fragment else { continue }
        fragment.borderBox.origin = Point(
          x: contentOrigin.x + (axes.isMainHorizontal ? physicalMain : physicalCross)
            + item.relativeOffset.x,
          y: contentOrigin.y + (axes.isMainHorizontal ? physicalCross : physicalMain)
            + item.relativeOffset.y)
        contents.fragments.append(.box(fragment))
      }
      cross += lineCross + layout.lineGap + lineBetween
    }
    contents.height = axes.isMainHorizontal ? crossSize : mainSize
    contents.hasInFlowChildren = !items.isEmpty
    contents.hasOnlyCollapsedThroughChildren = items.isEmpty
    return contents
  }

  private var isWrapReverse: Bool { style.flexWrap == .wrapReverse }

  /// Where each item's border box starts on the main axis, from the main
  /// start: `auto` margins take the free space first, `justify-content`
  /// what is left.
  private func mainPositions(_ line: FlexLine, _ items: [FlexItem], mainSize: Double) -> [Double] {
    let outer = line.items.reduce(0.0) { $0 + items[$1].outerMain(items[$1].targetMainSize, axes) }
    let free = mainSize - outer - layout.itemGap * Double(max(0, line.items.count - 1))
    let autoMargins = line.items.reduce(0) {
      $0 + (items[$1].mainMargins.start == nil ? 1 : 0) + (items[$1].mainMargins.end == nil ? 1 : 0)
    }
    let autoMargin = autoMargins > 0 && free > 0 ? free / Double(autoMargins) : 0
    let (start, between) =
      autoMargins > 0 && free > 0
      ? (0, 0)
      : ContentPlacement(
        value: style.justifyContent, free: free, count: line.items.count,
        isFlexEnd: ContentPlacement.isFlexEnd(
          style.justifyContent, reversed: isDirectionReverse, axes: axes)
      ).offsets
    var position = start
    return line.items.map { index in
      let item = items[index]
      position += item.mainMargins.start ?? autoMargin
      defer {
        position +=
          item.targetMainSize + item.mainEdges(axes) + (item.mainMargins.end ?? autoMargin)
        position += layout.itemGap + between
      }
      return position
    }
  }

  private var isDirectionReverse: Bool {
    style.flexDirection == .rowReverse || style.flexDirection == .columnReverse
  }

  /// Where an item's border box starts across its line: `auto` margins
  /// share the free space, else `align-self` places it. An item that takes
  /// part in baseline alignment has its baseline at the line's, and one in
  /// last-baseline alignment its last baseline at the line's last baseline.
  private func crossOffset(
    _ item: FlexItem, lineCross: Double, lineBaselines: (first: Double?, last: Double?)
  ) -> Double {
    let free = lineCross - item.outerCross(axes)
    let start = item.crossMargins.start
    let end = item.crossMargins.end
    if start == nil || end == nil, free > 0 {
      if start == nil, end == nil { return free / 2 }
      return start ?? free
    }
    let marginStart = start ?? 0
    if let baseline = item.baseline, let lineBaseline = lineBaselines.first {
      return lineBaseline - baseline + marginStart
    }
    if let baseline = item.lastBaseline, let lineBaseline = lineBaselines.last {
      return lineCross - (lineBaseline - baseline) - item.outerCross(axes) + marginStart
    }
    let isOverflowingSafely = free < 0 && item.isSafelyAligned(container: style)
    switch isOverflowingSafely ? .start : item.alignment(container: style) {
    case .center: return marginStart + free / 2
    case .flowEnd: return marginStart + free
    // `start` and `end` follow the writing mode, whose start on the cross
    // axis is the cross start unless `wrap-reverse` swaps them. `last
    // baseline` takes its fallback, `safe end` (CSS Box Alignment 3,
    // section 4.2).
    case .end, .lastBaseline, .selfEnd: return marginStart + (isWrapReverse ? 0 : free)
    case .start, .selfStart: return marginStart + (isWrapReverse ? free : 0)
    default: return marginStart
    }
  }
}
