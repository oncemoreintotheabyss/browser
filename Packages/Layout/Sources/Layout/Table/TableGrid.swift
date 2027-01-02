/// A table's boxes sorted out for layout: its rows by
/// row group in the order they are laid out (CSS 2, section 17.2: a
/// `table-header-group` comes before every other row and a
/// `table-footer-group` after, the first of each only; rows directly in
/// the table form groups of their own), each cell in the slots it takes.
struct TableGrid {
  struct Row {
    var box: Box
    var cells: [TableCell]
  }

  struct RowGroup {
    /// The row group's box, or nil for rows directly in the table.
    var box: Box?
    var rows: [Row]
  }

  var groups: [RowGroup] = []

  /// The `table-column` boxes, and the `table-column-group` boxes without any.
  var columnBoxes: [TableColumnBox] = []

  /// The `table-column` boxes and the `table-column-group` boxes, with their
  /// own styles, for their borders and backgrounds.
  var ownColumns: [TableColumnBox] = []
  var ownColumnGroups: [TableColumnBox] = []

  /// The number of columns: in the automatic algorithm, once those nothing
  /// tells apart are merged.
  var columnCount = 0

  init(table: Box) {
    var header: RowGroup?
    var footer: RowGroup?
    var body: [RowGroup] = []
    var loose: [Box] = []
    func endLoose() {
      if !loose.isEmpty { body.append(RowGroup(box: nil, rows: Self.rows(loose))) }
      loose = []
    }
    for child in table.children {
      switch child.tablePart {
      case .tableColumn, .tableColumnGroup:
        addColumns(child)
      case .tableRow:
        loose.append(child)
      case .tableHeaderGroup where header == nil:
        endLoose()
        header = Self.group(child)
      case .tableFooterGroup where footer == nil:
        endLoose()
        footer = Self.group(child)
      case .tableRowGroup, .tableHeaderGroup, .tableFooterGroup:
        endLoose()
        body.append(Self.group(child))
      default:
        continue
      }
    }
    endLoose()
    groups = [header].compactMap(\.self) + body + [footer].compactMap(\.self)
    if table.hasFixedTableLayout {
      let ends = groups.flatMap(\.rows).flatMap(\.cells).map(\.columns.upperBound)
      columnCount = max(ends.max() ?? 0, columnBoxes.last?.columns.upperBound ?? 0)
    } else {
      mergeColumns()
    }
    if let borders = table.collapsedBorders {
      apply(borders, direction: table.style.direction)
    }
  }

  /// Adds a `table-column` or `table-column-group` after the columns already
  /// here.
  private mutating func addColumns(_ box: Box) {
    let count = columnBoxes.count
    columnBoxes.add(box)
    let added = columnBoxes[count...]
    let members = box.children.filter { $0.tablePart == .tableColumn }
    if box.tablePart == .tableColumnGroup {
      ownColumns += zip(members, added).map {
        TableColumnBox(node: $0.node, style: $0.style, columns: $1.columns)
      }
      guard let first = added.first, let last = added.last else { return }
      ownColumnGroups.append(
        TableColumnBox(
          node: box.node, style: box.style,
          columns: first.columns.lowerBound..<last.columns.upperBound))
    } else {
      ownColumns += added
    }
  }

  private static func group(_ box: Box) -> RowGroup {
    RowGroup(box: box, rows: rows(box.children.filter { $0.tablePart == .tableRow }))
  }

  private static func rows(_ boxes: [Box]) -> [Row] {
    var slots = TableSlots(rowCount: boxes.count)
    return boxes.enumerated().map { index, box in
      let cells = box.children.filter { $0.tablePart == .tableCell }
      return Row(box: box, cells: slots.place(cells, inRow: index))
    }
  }
}
