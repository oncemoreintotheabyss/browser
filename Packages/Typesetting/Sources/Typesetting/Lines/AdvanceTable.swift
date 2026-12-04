/// How wide each stretch of a paragraph's text is, from shaping the whole
/// paragraph once.
///
/// Each cluster's advance is charged to the cluster's first code unit, so
/// the width of a range is exact when the range starts and ends between
/// clusters, which is where lines break. A range that ends inside a
/// ligature is given all of the ligature or none of it. An atomic inline's
/// width is charged to its one character. The width of a line that is
/// actually built comes from shaping that line, not from here; this is the
/// estimate that decides where lines end.
///
/// Letter spacing (``LetterSpacing``) is counted between the units of a
/// range in text order, which is the order on the line except where bidi
/// reordering moves text between spans of different spacing.
struct AdvanceTable {
  /// Entry `i` is the total advance of the clusters that start before
  /// UTF-16 offset `i`.
  private let totals: [Double]

  /// Entry `i` is the total letter spacing before the units that start
  /// before UTF-16 offset `i`.
  private let gapTotals: [Double]

  /// The letter spacing units, in text order.
  private let units: [LetterSpacing.Unit]

  private let offsets: [Int]

  init(session: ShapingSession, items: [TextItem]) {
    var advances = [Double](repeating: 0, count: session.text.codeUnits.count)
    for item in items {
      if let atomicInline = session.text.atomicInlines[item.spanIndex] {
        advances[session.text.offsets[item.range.lowerBound]] += atomicInline.width
        continue
      }
      for glyph in session.runs(of: item).flatMap(\.glyphs)
      where advances.indices.contains(glyph.cluster) {
        advances[glyph.cluster] += glyph.advance
      }
    }
    let units = items.flatMap { LetterSpacing.units(of: $0, session: session) }
    var gaps = [Double](repeating: 0, count: advances.count)
    for (previous, unit) in zip(units, units.dropFirst()) {
      gaps[unit.offset] += LetterSpacing.gap(between: previous, and: unit)
    }
    totals = Self.runningTotals(of: advances)
    gapTotals = Self.runningTotals(of: gaps)
    self.units = units
    offsets = session.text.offsets
  }

  /// The width of a range of scalars, letter spacing between its units
  /// included.
  func width(of range: Range<Int>) -> Double {
    let start = offsets[range.lowerBound]
    let end = offsets[range.upperBound]
    let spacing = gapTotals[end] - gapTotals[start]
    return totals[end] - totals[start] + spacing - gapBeforeFirstUnit(from: start, to: end)
  }

  /// The width of a range of scalars without letter spacing.
  func advanceWidth(of range: Range<Int>) -> Double {
    totals[offsets[range.upperBound]] - totals[offsets[range.lowerBound]]
  }

  /// The gap charged to the first unit of a range, which is to the unit
  /// before the range and so not in it.
  private func gapBeforeFirstUnit(from start: Int, to end: Int) -> Double {
    guard let first = firstUnit(atOrAfter: start), first > 0, units[first].offset < end else {
      return 0
    }
    return LetterSpacing.gap(between: units[first - 1], and: units[first])
  }

  private func firstUnit(atOrAfter offset: Int) -> Int? {
    var low = 0
    var high = units.count
    while low < high {
      let middle = (low + high) / 2
      if units[middle].offset < offset { low = middle + 1 } else { high = middle }
    }
    return low < units.count ? low : nil
  }

  private static func runningTotals(of values: [Double]) -> [Double] {
    var totals: [Double] = [0]
    totals.reserveCapacity(values.count + 1)
    var total = 0.0
    for value in values {
      total += value
      totals.append(total)
    }
    return totals
  }
}
