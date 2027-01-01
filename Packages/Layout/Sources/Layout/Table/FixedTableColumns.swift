import StyleOutput

/// A table's column widths by the fixed table layout algorithm
/// ([CSS 2, section 17.5.2.1](https://drafts.csswg.org/css2/#fixed-table-layout),
/// in the detail of
/// [CSS Tables 3, section 3.9.3.1](https://drafts.csswg.org/css-tables-3/#changes-to-width-distribution-in-fixed-mode)):
/// each column has the width of its `col`, or else of its cell in the first
/// row, and what the cells contain counts for nothing.
struct FixedTableColumns {
  enum Width {
    case auto
    case length(Double)
    /// `padding` is what a cell with `box-sizing: content-box` adds.
    case percentage(Double, padding: Double)
  }

  private(set) var widths: [Width]

  /// The horizontal `border-spacing`.
  let spacing: Double

  init(table: Box) {
    let grid = TableGrid(table: table)
    widths = Array(repeating: .auto, count: grid.columnCount)
    spacing = table.cellSpacing.horizontal
    for box in grid.columnBoxes {
      let width = Self.width(TableMeasure(column: box.style), padding: 0)
      for column in box.columns { widths[column] = width }
    }
    guard let firstRow = grid.groups.flatMap(\.rows).first else { return }
    for cell in firstRow.cells {
      share(cell)
    }
  }

  /// Gives a cell's width to the columns it is in that have none, an equal
  /// part each.
  private mutating func share(_ cell: TableCell) {
    let style = cell.box.style
    let edges = BoxEdges(style: style, containingBlockWidth: 0).horizontal
    let count = Double(cell.columns.count)
    // A cell that spans shares its percentage only, without its padding.
    let padding = count == 1 && style.boxSizing == .contentBox ? edges : 0
    let width =
      switch Self.width(TableMeasure(cell: style, contents: .zero), padding: padding) {
      case .auto: Width.auto
      case .length(let length): Width.length(max(0, length - spacing * (count - 1)) / count)
      case .percentage(let percent, let padding):
        Width.percentage(percent / count, padding: padding)
      }
    for column in cell.columns {
      if case .auto = widths[column] { widths[column] = width }
    }
  }

  private static func width(_ measure: TableMeasure, padding: Double) -> Width {
    if measure.percentage > 0 { return .percentage(measure.percentage, padding: padding) }
    return measure.isConstrained ? .length(measure.maximum) : .auto
  }

  /// The least the table can be: its columns' lengths and the spacing around
  /// them. Columns without a length can be 0 wide.
  var minimum: Double { lengths.reduce(0, +) + totalSpacing }

  /// The spacing around every column: none for a table without columns.
  private var totalSpacing: Double {
    widths.isEmpty ? 0 : spacing * Double(widths.count + 1)
  }

  /// Each column's length, 0 when it has none.
  private var lengths: [Double] {
    widths.map { if case .length(let length) = $0 { length } else { 0 } }
  }

  /// The columns of a table whose content box is `width` wide.
  func tracks(in width: Double) -> TableTracks {
    TableTracks(sizes: widths(sharing: width - totalSpacing), spacing: spacing)
  }

  /// The columns' widths when they share `available`: lengths first, then
  /// percentages, all made smaller alike when they do not fit. What is left
  /// goes to the columns without a width, an equal part each, or to the
  /// others, in proportion to their widths.
  private func widths(sharing available: Double) -> [Double] {
    let lengths = lengths
    let percentages: [Double] = widths.map {
      if case .percentage(let percent, let padding) = $0 {
        percent * available / 100 + padding
      } else {
        0
      }
    }
    let left = available - lengths.reduce(0, +)
    let wanted = percentages.reduce(0, +)
    if wanted > left {
      let scale = max(0, left) / wanted
      return zip(lengths, percentages).map { $0 + $1 * scale }
    }
    let autos: [Double] = widths.map { if case .auto = $0 { 1 } else { 0 } }
    let takers = [autos, lengths, percentages].first { $0.contains { $0 > 0 } }
    return SpannedTracks.adding(
      left - wanted, to: zip(lengths, percentages).map(+),
      inProportionTo: takers ?? widths.map { _ in 1 })
  }
}

extension Box {
  /// Whether the table's columns are laid out by the fixed algorithm:
  /// `table-layout: fixed`, and a width other than `auto` and `max-content`
  /// ([CSS Tables 3, "Table layout algorithms"](https://drafts.csswg.org/css-tables-3/#table-layout-property)).
  var hasFixedTableLayout: Bool {
    style.tableLayout == .fixed && style.width != .auto && style.width != .maxContent
  }
}
