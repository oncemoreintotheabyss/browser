import StyleOutput

/// Where each item goes in the grid: its rows and columns as ranges of
/// track indices from 0, and how many rows and columns the grid has once
/// implicit tracks are added.
///
/// [CSS Grid Layout 2, section 8.5](https://drafts.csswg.org/css-grid-2/#auto-placement-algo):
/// items with a definite position on both axes first, then those definite
/// on the flow's major axis, then the rest, each at the first free area
/// after a cursor (or from the start, `dense`). Lines are numbers from 1;
/// a negative number counts from the end of the explicit grid; a line
/// before the first is clamped to it, as implicit tracks before the
/// explicit grid are not made.
struct GridPlacement {
  struct Area: Hashable {
    var rows: Range<Int>
    var columns: Range<Int>
  }

  private(set) var areas: [Area] = []
  private(set) var rowCount = 0
  private(set) var columnCount = 0

  init(items: [Box], container: ComputedStyle) {
    let isColumnFlow = [.column, .columnDense].contains(container.gridAutoFlow)
    let isDense = [.rowDense, .columnDense].contains(container.gridAutoFlow)
    // Placed on a "major" axis (rows for row flow) and a "minor" one.
    let explicitColumns = container.gridTemplateColumns.explicitSizes.count
    let explicitRows = container.gridTemplateRows.explicitSizes.count
    let explicitMajor = isColumnFlow ? explicitColumns : explicitRows
    let explicitMinor = isColumnFlow ? explicitRows : explicitColumns
    let spans = items.map { item -> (major: Span, minor: Span) in
      let style = item.style
      let rows = Span(
        start: style.gridRowStart, end: style.gridRowEnd,
        explicit: isColumnFlow ? explicitMinor : explicitMajor)
      let columns = Span(
        start: style.gridColumnStart, end: style.gridColumnEnd,
        explicit: isColumnFlow ? explicitMajor : explicitMinor)
      return isColumnFlow ? (columns, rows) : (rows, columns)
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

/// One axis of an item's placement: a definite range of tracks, or a span
/// to be placed automatically.
struct Span {
  /// The tracks, when the position is definite.
  let range: Range<Int>?
  /// How many tracks it spans.
  let count: Int

  /// How far it reaches into the grid: its end when definite, else its span.
  var extent: Int { range?.upperBound ?? count }

  /// Section 8.3: from two placement properties and the explicit grid's
  /// number of tracks on the axis.
  init(start: GridLine, end: GridLine, explicit: Int) {
    func index(_ line: Int) -> Int {
      let resolved = line > 0 ? line : explicit + 2 + line
      return max(1, resolved) - 1
    }
    switch (Line(start), Line(end)) {
    case (.line(let first), .line(let last)):
      let (low, high) = (index(first), index(last))
      range = low == high ? low..<(low + 1) : min(low, high)..<max(low, high)
    case (.line(let first), .span(let tracks)):
      range = index(first)..<(index(first) + tracks)
    case (.line(let first), .auto):
      range = index(first)..<(index(first) + 1)
    case (.span(let tracks), .line(let last)):
      let high = max(index(last), tracks)
      range = (high - tracks)..<high
    case (.auto, .line(let last)):
      let high = max(index(last), 1)
      range = (high - 1)..<high
    case (.span(let first), .span), (.span(let first), .auto):
      range = nil
      count = first
      return
    case (.auto, .span(let last)):
      range = nil
      count = last
      return
    case (.auto, .auto):
      range = nil
      count = 1
      return
    }
    count = range?.count ?? 1
  }

  /// A placement property as this places it: a named line as `auto` and a
  /// named span as a span of its count, since line names are not resolved
  /// yet (#871).
  private enum Line {
    case auto
    case line(Int)
    case span(Int)

    init(_ line: GridLine) {
      switch line {
      case .auto, .named: self = .auto
      case .line(let number): self = .line(number)
      case .span(let count), .namedSpan(_, let count): self = .span(count)
      }
    }
  }
}
