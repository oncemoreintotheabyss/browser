/// Gives the cells of one row group their slots
/// ([HTML, "algorithm for processing rows"](https://html.spec.whatwg.org/multipage/tables.html#algorithm-for-processing-rows)):
/// each cell takes the first column that no cell from a row above still
/// takes, and as many columns and rows as it spans. A cell never spans past
/// the end of its row group. Two cells can overlap where one spans columns
/// into a slot a cell from above takes, as in HTML.
struct TableSlots {
  let rowCount: Int

  /// For each column, how many rows, from the current one on, a cell placed
  /// already takes.
  private var rowsTaken: [Int] = []

  init(rowCount: Int) {
    self.rowCount = rowCount
  }

  /// The cells of row `row`, which comes after every row placed before it.
  mutating func place(_ boxes: [Box], inRow row: Int) -> [TableCell] {
    var column = 0
    let cells = boxes.map { box in
      while column < rowsTaken.count, rowsTaken[column] > 0 { column += 1 }
      let rowsLeft = rowCount - row
      let rowSpan = min(box.tableSpan.rows ?? rowsLeft, rowsLeft)
      let columns = column..<(column + box.tableSpan.columns)
      take(columns, rows: rowSpan)
      column = columns.upperBound
      return TableCell(box: box, columns: columns, rows: row..<(row + rowSpan))
    }
    rowsTaken = rowsTaken.map { max(0, $0 - 1) }
    return cells
  }

  private mutating func take(_ columns: Range<Int>, rows: Int) {
    if rowsTaken.count < columns.upperBound {
      rowsTaken += Array(repeating: 0, count: columns.upperBound - rowsTaken.count)
    }
    for column in columns {
      rowsTaken[column] = max(rowsTaken[column], rows)
    }
  }
}
