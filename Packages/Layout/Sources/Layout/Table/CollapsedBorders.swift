import StyleOutput

/// The borders of a table with `border-collapse: collapse`: for each piece of
/// the lines between its slots, the border that wins there
/// ([CSS 2, section 17.6.2](https://drafts.csswg.org/css2/#collapsing-borders)).
///
/// A piece is the edge of one slot, so a cell that spans can have different
/// borders along one side. There is none inside a cell.
struct CollapsedBorders: Hashable, Sendable {
  let columnCount: Int
  let rowCount: Int

  /// The pieces between rows: `rowLines[line][column]`, where line 0 is above
  /// the first row.
  private(set) var rowLines: [[CollapsedBorder]]

  /// The pieces between columns: `columnLines[line][row]`, where line 0 is
  /// before the first column.
  private(set) var columnLines: [[CollapsedBorder]]

  /// Resolves the borders of `grid`, which has those of its boxes as they
  /// were computed, in the order CSS 2 breaks ties: cells, rows, row groups,
  /// columns, column groups, and the table, each from the start and top.
  init(grid: TableGrid, table: ComputedStyle) {
    let rows = grid.groups.flatMap(\.rows)
    columnCount = grid.columnCount
    rowCount = rows.count
    rowLines = Array(
      repeating: Array(repeating: CollapsedBorder(), count: columnCount), count: rowCount + 1)
    columnLines = Array(
      repeating: Array(repeating: CollapsedBorder(), count: rowCount), count: columnCount + 1)
    guard columnCount > 0, rowCount > 0 else { return }

    let allColumns = 0..<columnCount
    let allRows = 0..<rowCount
    let cells = grid.placedCells
    func consider(_ style: ComputedStyle, rows: Range<Int>, columns: Range<Int>) {
      putForward(
        CollapsedBoxBorders(style, direction: table.direction), rows: rows, columns: columns)
    }
    for cell in cells { consider(cell.style, rows: cell.rows, columns: cell.columns) }
    for (index, row) in rows.enumerated() {
      consider(row.box.style, rows: index..<(index + 1), columns: allColumns)
    }
    var start = 0
    for group in grid.groups {
      let end = start + group.rows.count
      if let box = group.box { consider(box.style, rows: start..<end, columns: allColumns) }
      start = end
    }
    for column in grid.columnBorders + grid.columnGroupBorders {
      consider(column.style, rows: allRows, columns: column.columns)
    }
    consider(table, rows: allRows, columns: allColumns)
    for cell in cells { clearInside(rows: cell.rows, columns: cell.columns) }
  }

  /// Puts a box's borders forward for the pieces around its slots.
  private mutating func putForward(
    _ borders: CollapsedBoxBorders, rows: Range<Int>, columns: Range<Int>
  ) {
    guard !rows.isEmpty, !columns.isEmpty else { return }
    for column in columns {
      Self.consider(borders.top, for: &rowLines[rows.lowerBound][column])
      Self.consider(borders.bottom, for: &rowLines[rows.upperBound][column])
    }
    for row in rows {
      Self.consider(borders.start, for: &columnLines[columns.lowerBound][row])
      Self.consider(borders.end, for: &columnLines[columns.upperBound][row])
    }
  }

  private static func consider(_ border: CollapsedBorder, for piece: inout CollapsedBorder) {
    if border.wins(over: piece) { piece = border }
  }

  /// Takes away what rows and columns put inside a cell that spans them.
  private mutating func clearInside(rows: Range<Int>, columns: Range<Int>) {
    for line in rows.dropFirst() {
      for column in columns { rowLines[line][column] = CollapsedBorder() }
    }
    for line in columns.dropFirst() {
      for row in rows { columnLines[line][row] = CollapsedBorder() }
    }
  }

  /// The border widths of a cell, or of the whole table when it is all the
  /// slots: half of the widest piece along each side, the other half being
  /// its neighbor's.
  func widths(rows: Range<Int>, columns: Range<Int>, direction: Direction) -> EdgeSizes {
    guard !rows.isEmpty, !columns.isEmpty else { return .zero }
    func half(_ pieces: ArraySlice<CollapsedBorder>) -> Double {
      (pieces.map(\.width).max() ?? 0) / 2
    }
    let start = half(columnLines[columns.lowerBound][rows])
    let end = half(columnLines[columns.upperBound][rows])
    let isRightToLeft = direction == .rightToLeft
    return EdgeSizes(
      top: half(rowLines[rows.lowerBound][columns]),
      right: isRightToLeft ? start : end,
      bottom: half(rowLines[rows.upperBound][columns]),
      left: isRightToLeft ? end : start)
  }
}

extension TableGrid {
  /// A cell among all the table's rows.
  struct PlacedCell {
    var style: ComputedStyle
    var rows: Range<Int>
    var columns: Range<Int>
  }

  var placedCells: [PlacedCell] {
    var start = 0
    return groups.flatMap { group in
      defer { start += group.rows.count }
      return group.rows.flatMap(\.cells).map {
        PlacedCell(
          style: $0.box.style, rows: ($0.rows.lowerBound + start)..<($0.rows.upperBound + start),
          columns: $0.columns)
      }
    }
  }

  /// Gives each cell its half of the borders around it in place of its own.
  mutating func apply(_ borders: CollapsedBorders, direction: Direction) {
    var start = 0
    for group in groups.indices {
      for row in groups[group].rows.indices {
        for index in groups[group].rows[row].cells.indices {
          let cell = groups[group].rows[row].cells[index]
          let rows = (cell.rows.lowerBound + start)..<(cell.rows.upperBound + start)
          groups[group].rows[row].cells[index].box.style.setBorderWidths(
            borders.widths(rows: rows, columns: cell.columns, direction: direction))
        }
      }
      start += groups[group].rows.count
    }
  }
}

extension Box {
  /// A table in the collapsing border model with its borders resolved: its own
  /// are half the widest along each side, and it has no padding
  /// ([CSS Tables 3, section 3.6.2](https://drafts.csswg.org/css-tables-3/#style-overrides)).
  /// Its cells get theirs in ``TableGrid``.
  func collapsingBorders() -> Box {
    guard isTable, style.borderCollapse == .collapse else { return self }
    var table = self
    let borders = CollapsedBorders(grid: TableGrid(table: self), table: style)
    table.collapsedBorders = borders
    table.style.setBorderWidths(
      borders.rowCount == 0 || borders.columnCount == 0
        ? BoxEdges(style: style, containingBlockWidth: 0).border
        : borders.widths(
          rows: 0..<borders.rowCount, columns: 0..<borders.columnCount, direction: style.direction))
    table.style.paddingTop = .zero
    table.style.paddingRight = .zero
    table.style.paddingBottom = .zero
    table.style.paddingLeft = .zero
    return table
  }
}

extension ComputedStyle {
  fileprivate mutating func setBorderWidths(_ widths: EdgeSizes) {
    borderTopWidth = widths.top
    borderRightWidth = widths.right
    borderBottomWidth = widths.bottom
    borderLeftWidth = widths.left
  }
}
