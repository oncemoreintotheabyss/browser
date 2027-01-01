/// A table's column widths by the automatic table layout algorithm
/// ([CSS 2, section 17.5.2.2](https://drafts.csswg.org/css2/#auto-table-layout)):
/// each column's minimum is the widest min-content width of its cells and
/// its maximum the widest max-content width (a cell's `width` counting as
/// both when it is a length), then the table's width is shared out:
/// between the minimums and maximums in proportion to how far apart they
/// are when it lies between their sums, in proportion to the maximums when
/// it is wider, and at the minimums when it is narrower. Widths are border
/// boxes of the cells.
///
/// A cell that spans columns widens them when together they are too narrow
/// for it, cells that span fewer columns first
/// ([CSS Tables 3, section 3.8.3](https://drafts.csswg.org/css-tables-3/#computing-column-measures)).
struct TableColumns {
  private(set) var minimums: [Double]
  private(set) var maximums: [Double]

  init(table: Box, widths: IntrinsicWidths) {
    let grid = TableGrid(table: table)
    minimums = Array(repeating: 0, count: grid.columnCount)
    maximums = minimums
    let cells = grid.groups.flatMap(\.rows).flatMap(\.cells)
    for cell in cells where cell.columns.count == 1 {
      widen(cell.columns.lowerBound, to: widths.contribution(of: cell.box))
    }
    for group in SpannedTracks.groups(cells, span: \.columns.count) {
      let before = self
      for cell in group {
        let needed = before.widened(cell.columns, for: widths.contribution(of: cell.box))
        for (column, sizes) in zip(cell.columns, needed) {
          widen(column, to: sizes)
        }
      }
    }
  }

  /// The table's min-content and max-content widths: the sums of its
  /// columns'.
  var tableSizes: IntrinsicSizes {
    IntrinsicSizes(minimum: minimums.reduce(0, +), maximum: maximums.reduce(0, +))
  }

  private mutating func widen(_ column: Int, to sizes: IntrinsicSizes) {
    minimums[column] = max(minimums[column], sizes.minimum)
    maximums[column] = max(maximums[column], sizes.maximum, minimums[column])
  }

  /// The sizes of `columns` with enough added for a cell that spans them: to
  /// the minimums first in proportion to how far each is from its maximum,
  /// and past the maximums in proportion to those.
  private func widened(_ columns: Range<Int>, for cell: IntrinsicSizes) -> [IntrinsicSizes] {
    let minimum = Array(minimums[columns])
    let maximum = Array(maximums[columns])
    let room = zip(minimum, maximum).map { $1 - $0 }
    let totalRoom = room.reduce(0, +)
    let missing = cell.minimum - minimum.reduce(0, +)
    let filled = SpannedTracks.adding(
      min(missing, totalRoom), to: minimum, inProportionTo: room)
    let newMinimums = SpannedTracks.adding(
      missing - totalRoom, to: filled, inProportionTo: maximum)
    let newMaximums = SpannedTracks.adding(
      cell.maximum - maximum.reduce(0, +), to: maximum, inProportionTo: maximum)
    return zip(newMinimums, newMaximums).map { IntrinsicSizes(minimum: $0, maximum: $1) }
  }

  /// The columns' widths for a table whose columns share `available`.
  func widths(sharing available: Double) -> [Double] {
    let minimum = minimums.reduce(0, +)
    let maximum = maximums.reduce(0, +)
    if available <= minimum { return minimums }
    if available <= maximum {
      let room = zip(minimums, maximums).map { $1 - $0 }
      return SpannedTracks.adding(available - minimum, to: minimums, inProportionTo: room)
    }
    return SpannedTracks.adding(available - maximum, to: maximums, inProportionTo: maximums)
  }
}
