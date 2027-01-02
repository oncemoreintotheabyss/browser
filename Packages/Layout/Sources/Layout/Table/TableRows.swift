import DisplayList
import StyleOutput

/// Lays out one row group's rows (CSS 2, sections 17.5.3 and 17.5.4): each
/// cell as a block at the width of the columns it spans; the row as tall as
/// its tallest cell or its own `height`; the rows a cell spans taller when
/// together they are too short for it; and each cell stretched to its rows,
/// its contents moved down by `vertical-align`.
///
/// The baselines of the cells aligned by it are at the row's, which is the
/// lowest of them when each has its contents at the top.
struct TableRows {
  let layout: TableLayout
  /// The columns, each as wide as the border boxes of its cells.
  let columns: TableTracks
  let columnAreas: TableColumnAreas

  /// A cell and its fragment, before it is stretched to its rows.
  private struct LaidOutCell {
    var cell: TableCell
    var fragment: BoxFragment
    /// The height its contents and edges need, whatever its `height`.
    var neededHeight: Double
    /// Its baseline, down from its top edge, when it is aligned by it.
    var baseline: Double?

    /// The height it asks of its rows when its baseline goes at
    /// `rowBaseline`.
    func height(rowBaseline: Double) -> Double {
      let offset = baseline.map { rowBaseline - $0 } ?? 0
      return max(fragment.borderBox.size.height, neededHeight + offset)
    }
  }

  /// The rows' fragments, relative to the start of the first column and the
  /// top of the first row.
  func layout(_ rows: [TableGrid.Row]) -> LaidOutRows {
    let cells = rows.map { $0.cells.map(laidOut) }
    let baselines = cells.map { $0.compactMap(\.baseline).max() }
    let heights = TableTracks(
      sizes: heights(of: rows, cells: cells, baselines: baselines),
      spacing: layout.table.cellSpacing.vertical)
    var fragments: [Fragment] = []
    var firstRow: [BoxFragment] = []
    for (index, row) in rows.enumerated() {
      let placed = cells[index].map {
        self.placed($0, rowBaseline: baselines[index] ?? 0, rowHeights: heights)
      }
      if index == 0 { firstRow = placed }
      fragments.append(
        .box(
          BoxFragment(
            kind: .block, node: row.box.node,
            borderBox: Rectangle(
              origin: Point(x: 0, y: heights.start(of: index)),
              size: Size(width: columns.extent, height: heights.sizes[index])),
            children: placed.map { .box($0) })))
    }
    // "If a row has no cell box aligned to its baseline, the baseline of that
    // row is the bottom content edge of the lowest cell in the row."
    let contentBottoms = firstRow.map {
      $0.borderBox.size.height - $0.border.bottom - $0.padding.bottom
    }
    let baseline = baselines.first.map { $0 ?? contentBottoms.max() ?? 0 }
    return LaidOutRows(
      fragments: fragments, height: heights.extent, rowHeights: heights.sizes, baseline: baseline)
  }

  struct LaidOutRows {
    var fragments: [Fragment]
    /// From the top of the first row to the end of the last.
    var height: Double
    var rowHeights: [Double]
    /// The first row's, or nil without rows.
    var baseline: Double?
  }

  /// Each row's height: its tallest cell of one row or its own `height`, then
  /// what the cells that span it with others add, those of the fewest rows
  /// first. The rows share what such a cell lacks in proportion to their
  /// heights; when none has any, the last one takes it all.
  private func heights(
    of rows: [TableGrid.Row], cells: [[LaidOutCell]], baselines: [Double?]
  ) -> [Double] {
    let spacing = layout.table.cellSpacing.vertical
    var heights = rows.indices.map { index in
      let tallest = cells[index].filter { $0.cell.rows.count == 1 }
        .map { $0.height(rowBaseline: baselines[index] ?? 0) }.max()
      return max(tallest ?? 0, specifiedHeight(of: rows[index].box))
    }
    for group in SpannedTracks.groups(cells.flatMap(\.self), span: \.cell.rows.count) {
      let before = heights
      for laidOut in group {
        let spanned = laidOut.cell.rows
        var shares = Array(before[spanned])
        if shares.allSatisfy({ $0 == 0 }) { shares[shares.count - 1] = 1 }
        let taller = SpannedTracks.adding(
          laidOut.height(rowBaseline: baselines[spanned.lowerBound] ?? 0)
            - TableTracks(sizes: before, spacing: spacing).extent(of: spanned),
          to: Array(before[spanned]), inProportionTo: shares)
        for (row, height) in zip(spanned, taller) {
          heights[row] = max(heights[row], height)
        }
      }
    }
    return heights
  }

  /// A cell stretched to its rows, where it goes in the row it starts in.
  private func placed(_ laidOut: LaidOutCell, rowBaseline: Double, rowHeights: TableTracks)
    -> BoxFragment
  {
    let cell = laidOut.cell
    var fragment = stretched(
      laidOut, to: rowHeights.extent(of: cell.rows), rowBaseline: rowBaseline)
    let isRightToLeft = layout.table.style.direction == .rightToLeft
    let start = columns.start(of: cell.columns.lowerBound)
    let left =
      isRightToLeft ? columns.extent - start - columns.extent(of: cell.columns) : start
    fragment.borderBox.origin = Point(x: left, y: 0)
    fragment.tableColumns = columnAreas.areas(for: cell)
    if cell.isHiddenWhenEmpty, layout.table.collapsedBorders == nil {
      fragment.isHiddenEmptyCell = true
    }
    return fragment
  }

  /// A cell laid out as a block at the width of its columns, at the origin.
  private func laidOut(_ cell: TableCell) -> LaidOutCell {
    let width = columns.extent(of: cell.columns)
    let edges = BoxEdges(style: cell.box.style, containingBlockWidth: layout.inside.width)
    var unused = FloatContext()
    let block = layout.blockLayout.layout(
      cell.box,
      in: ContainingBlock(width: width, height: nil, direction: layout.table.style.direction),
      at: .origin,
      floats: &unused,
      width: BlockWidth.Solution(
        content: max(0, width - edges.horizontal), marginLeft: 0, marginRight: 0)
    )
    var fragment = block.fragment
    fragment.borderBox.origin = .zero
    if layout.table.collapsedBorders != nil { fragment.collapsedBorders = [] }
    let contentsBottom = edges.border.top + edges.padding.top + block.contentHeight
    return LaidOutCell(
      cell: cell, fragment: fragment, neededHeight: block.contentHeight + edges.vertical,
      baseline: Self.alignment(of: cell.box.style) == .baseline
        ? fragment.firstBaseline ?? contentsBottom : nil)
  }

  /// A row's `height` when it is a length: a minimum for the row.
  private func specifiedHeight(of row: Box) -> Double {
    guard let height = row.style.height.lengthPercentage, !height.hasPercentage else { return 0 }
    return height.resolved(against: 0)
  }

  private enum Alignment {
    case baseline
    case bottom
    case middle
    case top
  }

  /// Where `vertical-align` puts a cell's contents. Values that say more about
  /// a line than about a cell mean `baseline`.
  private static func alignment(of style: ComputedStyle) -> Alignment {
    switch (style.baselineShift, style.alignmentBaseline) {
    case (.top, _): .top
    case (.bottom, _): .bottom
    case (.center, _), (.length, .middle), (.length, .central): .middle
    default: .baseline
    }
  }

  /// A cell made as tall as its row, with its contents placed by
  /// `vertical-align`.
  private func stretched(_ cell: LaidOutCell, to height: Double, rowBaseline: Double)
    -> BoxFragment
  {
    var fragment = cell.fragment
    let free = height - cell.neededHeight
    fragment.borderBox.size.height = height
    let offset: Double =
      switch Self.alignment(of: cell.cell.box.style) {
      case .baseline: cell.baseline.map { rowBaseline - $0 } ?? 0
      case .bottom: free
      case .middle: free / 2
      case .top: 0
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
