import StyleOutput

/// Where each item goes in the grid: its rows and columns as ranges of
/// track indices from 0, and how many rows and columns the grid has once
/// implicit tracks are added.
///
/// [CSS Grid Layout 2, section 8.5](https://drafts.csswg.org/css-grid-2/#auto-placement-algo):
/// items with a definite position on both axes first, then those definite
/// on the flow's major axis, then the rest, each at the first free area
/// after a cursor (or from the start, `dense`). `Span` resolves each item's
/// lines, numbered or named, against the explicit grid; a line before the
/// first is clamped to it, as implicit tracks before the explicit grid are
/// not made (#872).
struct GridPlacement {
  struct Area: Hashable {
    var rows: Range<Int>
    var columns: Range<Int>
  }

  private(set) var areas: [Area] = []
  private(set) var rowCount = 0
  private(set) var columnCount = 0

  /// The items placed in a grid whose explicit grid is `columns` by `rows`.
  init(items: [Box], container: ComputedStyle, columns: ExplicitGridAxis, rows: ExplicitGridAxis) {
    let isColumnFlow = [.column, .columnDense].contains(container.gridAutoFlow)
    let isDense = [.rowDense, .columnDense].contains(container.gridAutoFlow)
    // Placed on a "major" axis (rows for row flow) and a "minor" one.
    let explicitMajor = isColumnFlow ? columns.count : rows.count
    let explicitMinor = isColumnFlow ? rows.count : columns.count
    let spans = items.map { item -> (major: Span, minor: Span) in
      let style = item.style
      let rowSpan = Span(start: style.gridRowStart, end: style.gridRowEnd, axis: rows)
      let columnSpan = Span(start: style.gridColumnStart, end: style.gridColumnEnd, axis: columns)
      return isColumnFlow ? (columnSpan, rowSpan) : (rowSpan, columnSpan)
    }
    var grid = Occupancy(minorCount: max(explicitMinor, spans.map(\.minor.extent).max() ?? 0, 1))
    var placed: [(major: Range<Int>, minor: Range<Int>)?] = Array(
      repeating: nil, count: items.count)
    // Step 1: definite on both axes.
    for (index, span) in spans.enumerated() {
      guard let major = span.major.range, let minor = span.minor.range else { continue }
      placed[index] = (major, minor)
      grid.occupy(major: major, minor: minor)
    }
    // Step 2: definite on the major axis only, from the start of the minor.
    var majorCursors: [Int: Int] = [:]
    for (index, span) in spans.enumerated() where placed[index] == nil {
      guard let major = span.major.range else { continue }
      let start = isDense ? 0 : majorCursors[major.lowerBound, default: 0]
      let minor = grid.firstFreeMinor(major: major, span: span.minor.count, from: start)
      placed[index] = (major, minor)
      grid.occupy(major: major, minor: minor)
      majorCursors[major.lowerBound] = minor.upperBound
    }
    // Steps 3 and 4: the rest, by a cursor through the grid.
    var cursor = (major: 0, minor: 0)
    for (index, span) in spans.enumerated() where placed[index] == nil {
      if isDense { cursor = (0, 0) }
      let area = grid.nextFree(span: span, from: &cursor)
      placed[index] = area
      grid.occupy(major: area.major, minor: area.minor)
    }
    let majorCount = max(explicitMajor, grid.majorCount)
    rowCount = isColumnFlow ? grid.minorCount : majorCount
    columnCount = isColumnFlow ? majorCount : grid.minorCount
    areas = placed.map { area in
      guard let area else { return Area(rows: 0..<1, columns: 0..<1) }
      return isColumnFlow
        ? Area(rows: area.minor, columns: area.major) : Area(rows: area.major, columns: area.minor)
    }
  }
}
