import DisplayList
import StyleOutput

/// Lays out one row group's rows (CSS 2, sections 17.5.3 and 17.5.4): each
/// cell as a block at the width of the columns it spans; the row as tall as
/// its tallest cell or its own `height`; the rows a cell spans taller when
/// together they are too short for it; and each cell stretched to its rows,
/// its contents moved down by `vertical-align` (`middle` and `bottom`; every
/// other value, `baseline` included, keeps them at the top).
struct TableRows {
  let layout: TableLayout
  /// The columns, each as wide as the border boxes of its cells.
  let columns: TableTracks

  /// A cell and its fragment, before it is stretched to its rows.
  private struct LaidOutCell {
    var cell: TableCell
    var fragment: BoxFragment

    var height: Double { fragment.borderBox.size.height }
  }

  /// The rows' fragments, relative to the start of the first column and the
  /// top of the first row, and the height from there to the end of the last.
  func layout(_ rows: [TableGrid.Row]) -> (fragments: [Fragment], height: Double) {
    let cells = rows.map { $0.cells.map(laidOut) }
    let heights = TableTracks(
      sizes: heights(of: rows, cells: cells), spacing: layout.table.cellSpacing.vertical)
    var fragments: [Fragment] = []
    for (index, row) in rows.enumerated() {
      fragments.append(
        .box(
          BoxFragment(
            kind: .block, node: row.box.node,
            borderBox: Rectangle(
              origin: Point(x: 0, y: heights.start(of: index)),
              size: Size(width: columns.extent, height: heights.sizes[index])),
            children: cells[index].map { .box(placed($0, rowHeights: heights)) })))
    }
    return (fragments, heights.extent)
  }

  /// Each row's height: its tallest cell of one row or its own `height`, then
  /// what the cells that span it with others add, those of the fewest rows
  /// first. The rows share what such a cell lacks in proportion to their
  /// heights; when none has any, the last one takes it all.
  private func heights(of rows: [TableGrid.Row], cells: [[LaidOutCell]]) -> [Double] {
    let spacing = layout.table.cellSpacing.vertical
    var heights = zip(rows, cells).map { row, cells in
      let tallest = cells.filter { $0.cell.rows.count == 1 }.map(\.height).max() ?? 0
      return max(tallest, specifiedHeight(of: row.box))
    }
    for group in SpannedTracks.groups(cells.flatMap(\.self), span: \.cell.rows.count) {
      let before = heights
      for laidOut in group {
        let spanned = laidOut.cell.rows
        var shares = Array(before[spanned])
        if shares.allSatisfy({ $0 == 0 }) { shares[shares.count - 1] = 1 }
        let taller = SpannedTracks.adding(
          laidOut.height - TableTracks(sizes: before, spacing: spacing).extent(of: spanned),
          to: Array(before[spanned]), inProportionTo: shares)
        for (row, height) in zip(spanned, taller) {
          heights[row] = max(heights[row], height)
        }
      }
    }
    return heights
  }

  /// A cell stretched to its rows, where it goes in the row it starts in.
  private func placed(_ laidOut: LaidOutCell, rowHeights: TableTracks) -> BoxFragment {
    let cell = laidOut.cell
    var fragment = stretched(
      laidOut.fragment, to: rowHeights.extent(of: cell.rows), style: cell.box.style)
    let isRightToLeft = layout.table.style.direction == .rightToLeft
    let start = columns.start(of: cell.columns.lowerBound)
    let left =
      isRightToLeft ? columns.extent - start - columns.extent(of: cell.columns) : start
    fragment.borderBox.origin = Point(x: left, y: 0)
    return fragment
  }

  /// A cell laid out as a block at the width of its columns, at the origin.
  private func laidOut(_ cell: TableCell) -> LaidOutCell {
    let width = columns.extent(of: cell.columns)
    let edges = BoxEdges(style: cell.box.style, containingBlockWidth: layout.inside.width)
    var unused = FloatContext()
    var fragment = layout.blockLayout.layout(
      cell.box,
      in: ContainingBlock(width: width, height: nil, direction: layout.table.style.direction),
      at: .origin,
      floats: &unused,
      width: BlockWidth.Solution(
        content: max(0, width - edges.horizontal), marginLeft: 0, marginRight: 0)
    ).fragment
    fragment.borderBox.origin = .zero
    return LaidOutCell(cell: cell, fragment: fragment)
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
