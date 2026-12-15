import DisplayList
import StyleOutput

/// Lays out a flex container's contents: its items in flex lines, flexed
/// on the main axis and aligned on both.
///
/// [CSS Flexible Box Layout 1, section 9](https://drafts.csswg.org/css-flexbox-1/#layout-algorithm)
///
/// The container itself is sized as a block box is; this places what is
/// inside its content box, as `BlockLayout.layoutContents` does for flow
/// layout. Each item is laid out as a block that establishes a formatting
/// context of its own, at the width and (when flexed on a column or
/// stretched on a row) the height the algorithm gives it.
struct FlexLayout {
  let blockLayout: BlockLayout
  let container: Box
  let axes: FlexAxes
  /// The container's content box: its width, and its height when definite.
  let inside: ContainingBlock
  /// The container's `height`, `min-height`, and `max-height`.
  let height: BlockHeight

  init(blockLayout: BlockLayout, container: Box, inside: ContainingBlock, height: BlockHeight) {
    self.blockLayout = blockLayout
    self.container = container
    self.inside = inside
    self.height = height
    axes = FlexAxes(container: container.style)
  }

  /// The space on the main axis, when definite: the width for a row, the
  /// height for a column.
  var mainSpace: Double? { axes.isMainHorizontal ? inside.width : inside.height }

  /// The main size lines break at (section 9.3, step 5, "the flex
  /// container's inner main size"): the definite main space, or for a
  /// column of `auto` height its `max-height`, the largest it may become,
  /// as browsers do; with neither, lines do not break.
  var lineBreakSpace: Double? { mainSpace ?? height.maximum }

  /// The container's inner main size once its lines are known (section
  /// 9.3, step 4: "Determine the main size of the flex container using the
  /// rules of the formatting context in which it participates"): the
  /// definite main space, or for a column of `auto` height its longest
  /// line within `min-height` and `max-height`. Flexible lengths resolve
  /// against it and `justify-content` places items in it.
  func mainSize(lines: [FlexLine], items: [FlexItem]) -> Double {
    if let mainSpace { return mainSpace }
    let longest = lines.map { FlexLines.outerHypotheticalSize(of: $0, items, axes, gap: itemGap) }
    return height.used(contentHeight: longest.max() ?? 0)
  }

  /// The space on the cross axis, when definite.
  var crossSpace: Double? { axes.isMainHorizontal ? inside.height : inside.width }

  /// The gap between items on a line, and between lines (CSS Box Alignment
  /// 3, section 8): `column-gap` runs between columns, `row-gap` between
  /// rows; `normal` is 0, and a percentage of an indefinite size is 0.
  var itemGap: Double {
    axes.isMainHorizontal
      ? gap(container.style.columnGap, basis: inside.width)
      : gap(container.style.rowGap, basis: inside.height)
  }

  var lineGap: Double {
    axes.isMainHorizontal
      ? gap(container.style.rowGap, basis: inside.height)
      : gap(container.style.columnGap, basis: inside.width)
  }

  private func gap(_ value: Gap, basis: Double?) -> Double {
    guard case .lengthPercentage(let length) = value else { return 0 }
    guard let basis else { return length.hasPercentage ? 0 : length.resolved(against: 0) }
    return length.resolved(against: basis)
  }

  /// The contents: fragments relative to the container's border box, whose
  /// content box starts at `contentOrigin`, and the content height.
  func layout(contentOrigin: Point) -> BlockContents {
    var (items, lines) = lines()
    let mainSize = mainSize(lines: lines, items: items)
    for index in lines.indices {
      FlexibleLengths.resolve(&lines[index], in: &items, axes: axes, space: mainSize, gap: itemGap)
    }
    let crossSizes = lineCrossSizes(lines: lines, items: &items)
    let placement = FlexPlacement(
      layout: self, lines: lines, mainSize: mainSize, crossSizes: crossSizes)
    var contents = placement.place(&items, contentOrigin: contentOrigin)
    contents.fragments += staticPositions(contentOrigin: contentOrigin)
    return contents
  }

  /// The items, prepared and in `order`, and the flex lines they are
  /// collected into (section 9.3, step 5).
  func lines() -> (items: [FlexItem], lines: [FlexLine]) {
    let children = container.children.filter(\.isFlexItem)
    // `order` sorts the items, stably (section 5.4).
    let ordered = children.enumerated().sorted {
      ($0.element.style.order, $0.offset) < ($1.element.style.order, $1.offset)
    }
    let items = ordered.map {
      prepared(FlexItem(box: $0.element, axes: axes, containingBlockWidth: inside.width))
    }
    let lines = FlexLines.collect(items: items, axes: axes, space: lineBreakSpace, gap: itemGap)
    return (items, lines)
  }

  /// A placeholder for each absolutely positioned child, after the items:
  /// its static position is the container's content box, known only once
  /// the container is sized, so `AbsolutePositioning` reads it from the
  /// container's fragment (see ``FlexStaticPosition``).
  private func staticPositions(contentOrigin: Point) -> [Fragment] {
    container.children.compactMap { child in
      guard child.isAbsolutelyPositioned, let node = child.node else { return nil }
      return StaticPosition.placeholder(
        for: node, at: Rectangle(origin: contentOrigin, size: .zero))
    }
  }
}
