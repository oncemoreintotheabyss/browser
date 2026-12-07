/// A table's column widths by the automatic table layout algorithm
/// ([CSS 2, section 17.5.2.2](https://drafts.csswg.org/css2/#auto-table-layout)):
/// each column's minimum is the widest min-content width of its cells and
/// its maximum the widest max-content width (a cell's `width` counting as
/// both when it is a length), then the table's width is shared out:
/// between the minimums and maximums in proportion to how far apart they
/// are when it lies between their sums, in proportion to the maximums when
/// it is wider, and at the minimums when it is narrower. Widths are border
/// boxes of the cells.
struct TableColumns {
  let minimums: [Double]
  let maximums: [Double]

  init(table: Box, widths: IntrinsicWidths) {
    let grid = TableGrid(table: table)
    var minimums = Array(repeating: 0.0, count: grid.columnCount)
    var maximums = minimums
    for row in grid.groups.flatMap(\.rows) {
      for (column, cell) in row.cells.enumerated() {
        let contribution = widths.contribution(of: cell)
        minimums[column] = max(minimums[column], contribution.minimum)
        maximums[column] = max(maximums[column], contribution.maximum)
      }
    }
    self.minimums = minimums
    self.maximums = zip(minimums, maximums).map { max($0, $1) }
  }

  /// The table's min-content and max-content widths: the sums of its
  /// columns'.
  var tableSizes: IntrinsicSizes {
    IntrinsicSizes(minimum: minimums.reduce(0, +), maximum: maximums.reduce(0, +))
  }

  /// The columns' widths for a table whose columns share `available`.
  func widths(sharing available: Double) -> [Double] {
    let minimum = minimums.reduce(0, +)
    let maximum = maximums.reduce(0, +)
    if available <= minimum { return minimums }
    if available <= maximum {
      let share = (available - minimum) / (maximum - minimum)
      return zip(minimums, maximums).map { $0 + ($1 - $0) * share }
    }
    let extra = available - maximum
    guard maximum > 0 else {
      return maximums.map { $0 + extra / Double(max(1, maximums.count)) }
    }
    return maximums.map { $0 + extra * $0 / maximum }
  }
}
