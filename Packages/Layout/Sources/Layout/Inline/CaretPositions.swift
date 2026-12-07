import Typesetting

/// Where the caret goes between the characters of a shaped run: for each
/// UTF-16 offset in the run's range, its end included, the distance from
/// the run's origin.
///
/// A cluster (a letter with its marks, a ligature) is as wide as its glyphs'
/// advances, from its left-most glyph. Offsets inside a cluster share its
/// width evenly, so the two letters of a ligature each get half. In a
/// right-to-left run a cluster's first offset is at its right edge.
enum CaretPositions {
  static func of(_ run: ShapedRun) -> [Double] {
    let range = run.range
    guard !range.isEmpty else { return [0] }
    let clusters = Dictionary(grouping: run.glyphs, by: \.cluster)
    let starts = clusters.keys.filter(range.contains).sorted()
    guard !starts.isEmpty else {
      return evenlySpaced(count: range.count, width: run.advance)
    }
    let isRightToLeft = run.direction == .rightToLeft
    var positions = Array(repeating: 0.0, count: range.count + 1)
    // Code units before the first cluster (there should be none) start it.
    for (index, start) in starts.enumerated() {
      let glyphs = clusters[start] ?? []
      let left = glyphs.map(\.position.x).min() ?? 0
      let width = glyphs.reduce(0) { $0 + $1.advance }
      let end = index + 1 < starts.count ? starts[index + 1] : range.upperBound
      let first = index == 0 ? range.lowerBound : start
      let length = Double(end - start)
      for offset in first..<end {
        let fraction = Double(max(offset - start, 0)) / length
        positions[offset - range.lowerBound] =
          isRightToLeft ? left + width * (1 - fraction) : left + width * fraction
      }
      if end == range.upperBound {
        positions[range.count] = isRightToLeft ? left : left + width
      }
    }
    return positions
  }

  /// Positions for `count` code units of equal width side by side, from 0.
  static func evenlySpaced(count: Int, width: Double) -> [Double] {
    guard count > 0 else { return [0] }
    return (0...count).map { width * Double($0) / Double(count) }
  }
}
