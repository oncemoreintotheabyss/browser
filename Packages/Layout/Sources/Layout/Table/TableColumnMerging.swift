extension TableGrid {
  /// Merges each column that no cell starts or ends at the edge of into the
  /// one before it, so that `colspan=3` in a table that is two columns
  /// without it makes no third
  /// ([CSS Tables 3, "Track merging"](https://drafts.csswg.org/css-tables-3/#track-merging):
  /// "both the said track and the previous one are spanned by the exact same
  /// set of cells").
  mutating func mergeColumns() {
    let cells = groups.flatMap(\.rows).flatMap(\.cells)
    let edges = Set(cells.flatMap { [$0.columns.lowerBound, $0.columns.upperBound] }).sorted()
    let merged = Dictionary(uniqueKeysWithValues: zip(edges, edges.indices))
    for group in groups.indices {
      for row in groups[group].rows.indices {
        for cell in groups[group].rows[row].cells.indices {
          let columns = groups[group].rows[row].cells[cell].columns
          guard let start = merged[columns.lowerBound], let end = merged[columns.upperBound]
          else { continue }
          groups[group].rows[row].cells[cell].columns = start..<end
        }
      }
    }
  }
}
