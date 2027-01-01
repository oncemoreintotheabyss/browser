/// A table's column widths by the automatic table layout algorithm
/// ([CSS 2, section 17.5.2.2](https://drafts.csswg.org/css2/#auto-table-layout),
/// in the detail of
/// [CSS Tables 3, section 3.8.3](https://drafts.csswg.org/css-tables-3/#computing-column-measures)):
/// each column's measures come from its `col` and its cells, then the table's
/// width is shared out by them. Widths are border boxes of the cells, and
/// `border-spacing` goes between the columns, before the first, and after
/// the last.
///
/// A cell that spans columns widens them when together they are too narrow
/// for it, cells that span fewer columns first.
struct TableColumns {
  private(set) var columns: [TableColumn]

  /// The horizontal `border-spacing`.
  let spacing: Double

  init(table: Box, measurer: StyledTextMeasurer) {
    let grid = TableGrid(table: table)
    let widths = IntrinsicWidths(measurer: measurer)
    columns = Array(repeating: TableColumn(), count: grid.columnCount)
    spacing = table.cellSpacing.horizontal
    let cells = grid.groups.flatMap(\.rows).flatMap(\.cells).map { cell in
      MeasuredCell(
        cell: cell,
        measure: TableMeasure(cell: cell.box.style, contents: widths.contentSizes(of: cell.box)))
    }
    for cell in cells { columns[cell.columns.lowerBound].hasCells = true }
    measure(grid.columnBoxes, and: cells.filter { $0.columns.count == 1 })
    let ownMaximums = columns.map(\.maximum)
    for group in SpannedTracks.groups(cells, span: \.columns.count) {
      sharePercentages(of: group, ownMaximums: ownMaximums)
      widen(for: group)
    }
    limitPercentages()
  }

  private struct MeasuredCell {
    var cell: TableCell
    var measure: TableMeasure

    var columns: Range<Int> { cell.columns }
  }

  /// Takes the measures of `boxes` and of cells in one column each. In a
  /// column with a width, the contents of a cell without one count only as
  /// far as they must.
  private mutating func measure(_ boxes: [TableColumnBox], and cells: [MeasuredCell]) {
    for box in boxes {
      let measure = TableMeasure(column: box.style)
      for column in box.columns {
        columns[column].isConstrained = measure.isConstrained
        columns[column].percentage = measure.percentage
        columns[column].widen(minimum: measure.minimum, maximum: measure.maximum)
      }
    }
    // A cell that spans columns merged into this one is not "spanning only
    // that column".
    for cell in cells where cell.measure.isConstrained && cell.cell.box.tableSpan.columns == 1 {
      columns[cell.columns.lowerBound].isConstrained = true
    }
    for cell in cells {
      let column = cell.columns.lowerBound
      let measure = cell.measure
      let countsContents = measure.isConstrained || !columns[column].isConstrained
      columns[column].percentage = max(columns[column].percentage, measure.percentage)
      columns[column].widen(
        minimum: measure.minimum, maximum: countsContents ? measure.maximum : measure.minimum)
    }
  }

  /// Gives what is left of each cell's percentage to the columns it spans
  /// that have none, by their maximums before any cell that spans.
  private mutating func sharePercentages(of cells: [MeasuredCell], ownMaximums: [Double]) {
    let before = columns.map(\.percentage)
    for cell in cells {
      let left = cell.measure.percentage - before[cell.columns].reduce(0, +)
      let takers = cell.columns.filter { before[$0] == 0 }
      let shares = SpannedTracks.adding(
        left, to: takers.map { _ in 0 }, inProportionTo: takers.map { ownMaximums[$0] })
      for (column, share) in zip(takers, shares) {
        columns[column].percentage = max(columns[column].percentage, share)
      }
    }
  }

  /// Widens the columns each cell spans as a table of them as wide as the
  /// cell would.
  private mutating func widen(for cells: [MeasuredCell]) {
    let before = columns
    for cell in cells {
      let spanned = Array(before[cell.columns])
      let between = spacing * Double(spanned.count - 1)
      let minimums = spanned.widths(sharing: cell.measure.minimum - between)
      let maximum = cell.measure.maximum - between
      let isTooNarrow = spanned.map(\.maximum).reduce(0, +) < maximum
      let maximums = isTooNarrow ? spanned.widths(sharing: maximum) : spanned.map(\.maximum)
      for (index, column) in cell.columns.enumerated() {
        columns[column].widen(minimum: minimums[index], maximum: maximums[index])
      }
    }
  }

  /// Stops the percentages at 100 altogether, the first columns first.
  private mutating func limitPercentages() {
    var left = 100.0
    for index in columns.indices {
      columns[index].percentage = min(columns[index].percentage, left)
      left -= columns[index].percentage
    }
  }

  /// The table's min-content and max-content widths, the sums of its
  /// columns' and the spacing around them, and the width it takes when there
  /// is room.
  var tableSizes: IntrinsicSizes {
    let maximum = columns.map(\.maximum).reduce(0, +)
    return IntrinsicSizes(
      minimum: columns.map(\.minimum).reduce(0, +) + totalSpacing,
      maximum: maximum + totalSpacing,
      fitContentLimit: max(maximum, widthForPercentages) + totalSpacing)
  }

  /// The least width at which every column with a percentage is as wide as its
  /// maximum, and the others have theirs in what the percentages leave:
  /// infinite when they leave nothing.
  private var widthForPercentages: Double {
    let asking = columns.filter { $0.percentage > 0 }
    let left = 100 - asking.map(\.percentage).reduce(0, +)
    let others = columns.filter { $0.percentage == 0 }.map(\.maximum).reduce(0, +)
    let wanted = asking.map { $0.maximum * 100 / $0.percentage }.max() ?? 0
    guard others > 0, !asking.isEmpty else { return wanted }
    return left > 0 ? max(wanted, others * 100 / left) : .infinity
  }

  /// The spacing around every column: none for a table without columns.
  private var totalSpacing: Double {
    columns.isEmpty ? 0 : spacing * Double(columns.count + 1)
  }

  /// The columns of a table whose content box is `width` wide.
  func tracks(in width: Double) -> TableTracks {
    TableTracks(sizes: columns.widths(sharing: width - totalSpacing), spacing: spacing)
  }
}
