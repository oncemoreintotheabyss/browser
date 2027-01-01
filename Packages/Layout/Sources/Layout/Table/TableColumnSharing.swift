extension [TableColumn] {
  /// The columns' widths when together they take `available`, the spacing
  /// between them left out
  /// ([CSS Tables 3, "Distribution algorithm"](https://drafts.csswg.org/css-tables-3/#width-distribution-algorithm)).
  ///
  /// Columns go from their minimums to what they ask for in steps, those with
  /// a percentage first, then those with a width, then the rest; `available`
  /// falls between two of those steps, or past the last one.
  func widths(sharing available: Double) -> [Double] {
    let percentageWidths = map { Swift.max($0.minimum, $0.percentage * available / 100) }
    let steps = [
      map(\.minimum),
      percentageWidths,
      zip(self, percentageWidths).map { $0.percentage == 0 && $0.isConstrained ? $0.maximum : $1 },
      zip(self, percentageWidths).map { $0.percentage == 0 ? $0.maximum : $1 },
    ]
    var previous = steps[0]
    for step in steps {
      let total = step.reduce(0, +)
      if available <= total {
        let room = zip(previous, step).map { $1 - $0 }
        return SpannedTracks.adding(
          available - previous.reduce(0, +), to: previous, inProportionTo: room)
      }
      previous = step
    }
    return SpannedTracks.adding(
      available - previous.reduce(0, +), to: previous, inProportionTo: shares)
  }

  /// How much of the width no column asked for each takes
  /// ([CSS Tables 3, "Distributing excess width to columns"](https://drafts.csswg.org/css-tables-3/#distributing-width-to-columns)):
  /// it all goes to the first of these kinds of column that the table has.
  private var shares: [Double] {
    let candidates: [[Double]] = [
      map { $0.percentage == 0 && !$0.isConstrained && $0.hasCells ? $0.maximum : 0 },
      map { $0.percentage == 0 && !$0.isConstrained && $0.hasCells ? 1 : 0 },
      map { $0.percentage == 0 && $0.isConstrained ? $0.maximum : 0 },
      map(\.percentage),
      map { $0.hasCells ? 1 : 0 },
    ]
    return candidates.first { $0.contains { $0 > 0 } } ?? map { _ in 1 }
  }
}
