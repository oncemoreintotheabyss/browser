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

  init(blockLayout: BlockLayout, container: Box, inside: ContainingBlock) {
    self.blockLayout = blockLayout
    self.container = container
    self.inside = inside
    axes = FlexAxes(container: container.style)
  }

  /// The space on the main axis, when definite: the width for a row, the
  /// height for a column.
  var mainSpace: Double? { axes.isRow ? inside.width : inside.height }

  /// The space on the cross axis, when definite.
  var crossSpace: Double? { axes.isRow ? inside.height : inside.width }

  /// The gap between items on a line, and between lines (CSS Box Alignment
  /// 3, section 8): `column-gap` runs between columns, `row-gap` between
  /// rows; `normal` is 0, and a percentage of an indefinite size is 0.
  var itemGap: Double {
    axes.isRow
      ? gap(container.style.columnGap, basis: inside.width)
      : gap(container.style.rowGap, basis: inside.height)
  }

  var lineGap: Double {
    axes.isRow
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
    let children = container.children.filter(\.isFlexItem)
    // `order` sorts the items, stably (section 5.4).
    let ordered = children.enumerated().sorted {
      ($0.element.style.order, $0.offset) < ($1.element.style.order, $1.offset)
    }
    var items = ordered.map {
      prepared(FlexItem(box: $0.element, axes: axes, containingBlockWidth: inside.width))
    }
    var lines = FlexLines.collect(items: items, axes: axes, space: mainSpace, gap: itemGap)
    for index in lines.indices {
      FlexibleLengths.resolve(&lines[index], in: &items, axes: axes, space: mainSpace, gap: itemGap)
    }
    let crossSizes = lineCrossSizes(lines: lines, items: &items)
    let placement = FlexPlacement(layout: self, lines: lines, crossSizes: crossSizes)
    return placement.place(&items, contentOrigin: contentOrigin)
  }
}
