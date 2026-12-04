/// How wide each stretch of a paragraph's text is, from shaping the whole
/// paragraph once.
///
/// Each cluster's advance is charged to the cluster's first code unit, so
/// the width of a range is exact when the range starts and ends between
/// clusters, which is where lines break. A range that ends inside a
/// ligature is given all of the ligature or none of it. An atomic inline's
/// width is charged to its one character. The width of a
/// line that is actually built comes from shaping that line, not from
/// here; this is the estimate that decides where lines end.
struct AdvanceTable {
  /// Entry `i` is the total advance of the clusters that start before
  /// UTF-16 offset `i`.
  private let totals: [Double]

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
    var totals: [Double] = [0]
    totals.reserveCapacity(advances.count + 1)
    var total = 0.0
    for advance in advances {
      total += advance
      totals.append(total)
    }
    self.totals = totals
    offsets = session.text.offsets
  }

  /// The width of a range of scalars.
  func width(of range: Range<Int>) -> Double {
    totals[offsets[range.upperBound]] - totals[offsets[range.lowerBound]]
  }
}
