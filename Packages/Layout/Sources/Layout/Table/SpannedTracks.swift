/// Shares out what a cell needs beyond the columns or rows it spans.
enum SpannedTracks {
  /// `sizes` with `excess` added to them in proportion to `weights`, or
  /// equally when every weight is 0. Nothing is added when `excess` is not
  /// above 0.
  static func adding(_ excess: Double, to sizes: [Double], inProportionTo weights: [Double])
    -> [Double]
  {
    guard excess > 0, !sizes.isEmpty else { return sizes }
    let total = weights.reduce(0, +)
    guard total > 0 else { return sizes.map { $0 + excess / Double(sizes.count) } }
    return zip(sizes, weights).map { $0 + excess * $1 / total }
  }

  /// `cells` by how many tracks they span, the fewest first, leaving out
  /// those that span one.
  static func groups<Cell>(_ cells: [Cell], span: (Cell) -> Int) -> [[Cell]] {
    Dictionary(grouping: cells.filter { span($0) > 1 }, by: span)
      .sorted { $0.key < $1.key }
      .map(\.value)
  }
}
