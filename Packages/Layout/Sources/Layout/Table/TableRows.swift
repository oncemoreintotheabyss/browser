import DisplayList
import StyleOutput

/// Lays out one row group's rows (CSS 2, sections 17.5.3 and 17.5.4): each
/// cell as a block at its column's width; the row as tall as its tallest
/// cell or its own `height`; and each cell stretched to the row, its
/// contents moved down by `vertical-align` (`middle` and `bottom`; every
/// other value, `baseline` included, keeps them at the top).
struct TableRows {
  let layout: TableLayout
  /// The columns' widths, border boxes of the cells.
  let columns: [Double]

  /// The rows' fragments, relative to the top of the group, and the
  /// group's height.
  func layout(_ rows: [TableGrid.Row]) -> (fragments: [Fragment], height: Double) {
    var top = 0.0
    var fragments: [Fragment] = []
    let width = columns.reduce(0, +)
    for row in rows {
      let cells = row.cells.enumerated().map { laidOut($0.element, column: $0.offset) }
      let contentHeight = cells.map(\.borderBox.size.height).max() ?? 0
      let height = max(contentHeight, specifiedHeight(of: row.box))
      var start = 0.0
      var placed: [Fragment] = []
      for (column, cell) in zip(columns.indices, cells) {
        var fragment = stretched(cell, to: height, style: row.cells[column].style)
        let isRightToLeft = layout.table.style.direction == .rightToLeft
        let left = isRightToLeft ? width - start - columns[column] : start
        fragment.borderBox.origin = Point(x: left, y: 0)
        placed.append(.box(fragment))
        start += columns[column]
      }
      fragments.append(
        .box(
          BoxFragment(
            kind: .block, node: row.box.node,
            borderBox: Rectangle(
              origin: Point(x: 0, y: top), size: Size(width: width, height: height)),
            children: placed)))
      top += height
    }
    return (fragments, top)
  }

  /// A cell laid out as a block at its column's width, at the origin.
  private func laidOut(_ cell: Box, column: Int) -> BoxFragment {
    let width = column < columns.count ? columns[column] : 0
    let edges = BoxEdges(style: cell.style, containingBlockWidth: layout.inside.width)
    var unused = FloatContext()
    var fragment = layout.blockLayout.layout(
      cell,
      in: ContainingBlock(width: width, height: nil, direction: layout.table.style.direction),
      at: .origin,
      floats: &unused,
      width: BlockWidth.Solution(
        content: max(0, width - edges.horizontal), marginLeft: 0, marginRight: 0)
    ).fragment
    fragment.borderBox.origin = .zero
    return fragment
  }

  /// A row's `height` when it is a length: a minimum for the row.
  private func specifiedHeight(of row: Box) -> Double {
    guard let height = row.style.height.lengthPercentage, !height.hasPercentage else { return 0 }
    return height.resolved(against: 0)
  }

  /// A cell made as tall as its row, with its contents placed by
  /// `vertical-align`.
  private func stretched(_ cell: BoxFragment, to height: Double, style: ComputedStyle)
    -> BoxFragment
  {
    var fragment = cell
    let free = height - cell.borderBox.size.height
    fragment.borderBox.size.height = height
    let offset: Double =
      switch (style.baselineShift, style.alignmentBaseline) {
      case (.bottom, _): free
      case (.center, _), (.length, .middle), (.length, .central): free / 2
      default: 0
      }
    guard offset > 0 else { return fragment }
    fragment.children = fragment.children.map { child in
      switch child {
      case .box(var box):
        box.borderBox.origin.y += offset
        return .box(box)
      case .line(var line):
        line.rectangle.origin.y += offset
        return .line(line)
      default:
        return child
      }
    }
    return fragment
  }
}
