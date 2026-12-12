/// One flex line: the items on it, by their index in order-modified
/// document order.
struct FlexLine: Hashable, Sendable {
  var items: [Int]
}

/// Collecting items into flex lines (section 9.3, step 5).
enum FlexLines {
  /// A single-line container puts every item on one line, and so does a
  /// multi-line one whose main size is indefinite. Otherwise items go on
  /// the current line while their outer hypothetical main sizes, with the
  /// gaps between them, fit, and the first item of a line always does.
  static func collect(items: [FlexItem], axes: FlexAxes, space: Double?, gap: Double) -> [FlexLine]
  {
    guard !items.isEmpty else { return [] }
    guard axes.isMultiLine, let space else { return [FlexLine(items: Array(items.indices))] }
    var lines: [FlexLine] = []
    var current: [Int] = []
    var used = 0.0
    for (index, item) in items.enumerated() {
      let outer = item.outerMain(item.hypotheticalMainSize, axes)
      let needed = current.isEmpty ? outer : used + gap + outer
      if !current.isEmpty, needed > space + 1e-9 {
        lines.append(FlexLine(items: current))
        current = [index]
        used = outer
      } else {
        current.append(index)
        used = needed
      }
    }
    lines.append(FlexLine(items: current))
    return lines
  }

  /// A line's outer hypothetical main sizes with the gaps between them.
  static func outerHypotheticalSize(
    of line: FlexLine, _ items: [FlexItem], _ axes: FlexAxes, gap: Double
  ) -> Double {
    line.items.reduce(0.0) { $0 + items[$1].outerMain(items[$1].hypotheticalMainSize, axes) }
      + gap * Double(max(0, line.items.count - 1))
  }
}
