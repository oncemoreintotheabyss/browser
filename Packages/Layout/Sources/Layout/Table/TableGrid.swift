/// A table's boxes sorted out for layout: its captions, and its rows by
/// row group in the order they are laid out (CSS 2, section 17.2: a
/// `table-header-group` comes before every other row and a
/// `table-footer-group` after, the first of each only; rows directly in
/// the table form groups of their own).
///
/// Every cell takes one column: `colspan` and `rowspan` are not in the
/// styled tree yet.
struct TableGrid {
  struct Row {
    var box: Box
    var cells: [Box]
  }

  struct RowGroup {
    /// The row group's box, or nil for rows directly in the table.
    var box: Box?
    var rows: [Row]
  }

  var captions: [Box] = []
  var groups: [RowGroup] = []

  /// The number of columns: the most cells in a row.
  var columnCount: Int {
    groups.flatMap(\.rows).map(\.cells.count).max() ?? 0
  }

  init(table: Box) {
    var header: RowGroup?
    var footer: RowGroup?
    var body: [RowGroup] = []
    var loose: [Row] = []
    func endLoose() {
      if !loose.isEmpty { body.append(RowGroup(box: nil, rows: loose)) }
      loose = []
    }
    for child in table.children {
      switch child.tablePart {
      case .tableCaption:
        captions.append(child)
      case .tableRow:
        loose.append(Self.row(child))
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
  }

  private static func group(_ box: Box) -> RowGroup {
    RowGroup(box: box, rows: box.children.filter { $0.tablePart == .tableRow }.map(row))
  }

  private static func row(_ box: Box) -> Row {
    Row(box: box, cells: box.children.filter { $0.tablePart == .tableCell })
  }
}
