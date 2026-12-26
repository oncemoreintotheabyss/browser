import StyleOutput

/// Where each item goes in the grid: its rows and columns as ranges of
/// track indices from 0, and how many rows and columns the grid has once
/// implicit tracks are added.
///
/// [CSS Grid Layout 2, section 8.5](https://drafts.csswg.org/css-grid-2/#auto-placement-algo):
/// items with a definite position on both axes first, then those definite
/// on the flow's major axis, then the rest, each at the first free area
/// after a cursor (or from the start, `dense`). `Span` resolves each item's
/// lines, numbered or named, against the explicit grid.
///
/// A line before the explicit grid's first makes implicit tracks there
/// (section 8.3: "all implicit grid lines are assumed to have that name",
/// counting back from the start): tracks are then counted from the implicit
/// grid's first, and auto-placement starts there too ("the start-most row
/// in the implicit grid").
struct GridPlacement {
  struct Area: Hashable {
    var rows: Range<Int>
    var columns: Range<Int>
  }

  private(set) var areas: [Area] = []
  private(set) var rowCount = 0
  private(set) var columnCount = 0

  /// How many implicit rows come before the explicit grid's first.
  private(set) var leadingRows = 0

  /// How many implicit columns come before the explicit grid's first.
  private(set) var leadingColumns = 0

  /// The items placed in a grid whose explicit grid is `columns` by `rows`.
  init(items: [Box], container: ComputedStyle, columns: ExplicitGridAxis, rows: ExplicitGridAxis) {
    let isColumnFlow = [.column, .columnDense].contains(container.gridAutoFlow)
    let isDense = [.rowDense, .columnDense].contains(container.gridAutoFlow)
    let rowSpans = items.map {
      Span(start: $0.style.gridRowStart, end: $0.style.gridRowEnd, axis: rows)
    }
    let columnSpans = items.map {
      Span(start: $0.style.gridColumnStart, end: $0.style.gridColumnEnd, axis: columns)
    }
    leadingRows = Self.leadingTracks(rowSpans)
    leadingColumns = Self.leadingTracks(columnSpans)
    // Placed on a "major" axis (rows for row flow) and a "minor" one.
    let explicitMajor = isColumnFlow ? leadingColumns + columns.count : leadingRows + rows.count
    let explicitMinor = isColumnFlow ? leadingRows + rows.count : leadingColumns + columns.count
    let spans = zip(rowSpans, columnSpans).map {
      rowSpan, columnSpan -> (major: Span, minor: Span) in
      let row = rowSpan.shifted(by: leadingRows)
      let column = columnSpan.shifted(by: leadingColumns)
      return isColumnFlow ? (column, row) : (row, column)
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

  /// How many tracks the spans reach before the explicit grid's first line.
  private static func leadingTracks(_ spans: [Span]) -> Int {
    max(0, -(spans.compactMap(\.range?.lowerBound).min() ?? 0))
  }
}
