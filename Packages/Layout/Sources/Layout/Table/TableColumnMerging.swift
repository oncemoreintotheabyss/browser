extension TableGrid {
  /// Merges each column that nothing tells apart from the one before it into
  /// that one, so that `colspan=3` in a table that is two columns without it
  /// makes no third
  /// ([CSS Tables 3, "Track merging"](https://drafts.csswg.org/css-tables-3/#track-merging):
  /// "both the said track and the previous one are spanned by the exact same
  /// set of cells"). A column whose `col` has a width stays, whether or not it
  /// has cells.
  mutating func mergeColumns() {
    let cells = groups.flatMap(\.rows).flatMap(\.cells)
    let cellEnd = cells.map(\.columns.upperBound).max() ?? 0
    let end = max(cellEnd, columnBoxes.last?.columns.upperBound ?? 0)
    var isKept = Array(repeating: false, count: end)
    for cell in cells {
      isKept[cell.columns.lowerBound] = true
      if cell.columns.upperBound < cellEnd { isKept[cell.columns.upperBound] = true }
    }
    for box in columnBoxes where box.hasWidth {
      for column in box.columns { isKept[column] = true }
    }
    // For each column, and past the last, how many before it are kept.
    let keptBefore = isKept.reduce(into: [0]) { $0.append($0[$0.count - 1] + ($1 ? 1 : 0)) }
    func merged(_ columns: Range<Int>) -> Range<Int> {
      keptBefore[columns.lowerBound]..<keptBefore[columns.upperBound]
    }
    columnCount = keptBefore[end]
    func merged(_ boxes: [TableColumnBox]) -> [TableColumnBox] {
      boxes.map {
        TableColumnBox(node: $0.node, style: $0.style, columns: merged($0.columns))
      }
    }
    columnBoxes = merged(columnBoxes)
    ownColumns = merged(ownColumns)
    ownColumnGroups = merged(ownColumnGroups)
    for group in groups.indices {
      for row in groups[group].rows.indices {
        for cell in groups[group].rows[row].cells.indices {
          let columns = groups[group].rows[row].cells[cell].columns
          groups[group].rows[row].cells[cell].columns = merged(columns)
        }
      }
    }
  }
}
