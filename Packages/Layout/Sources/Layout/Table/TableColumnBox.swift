import StyleOutput

/// What a `table-column` or `table-column-group` box says about the columns
/// it stands for
/// ([HTML, "forming a table"](https://html.spec.whatwg.org/multipage/tables.html#forming-a-table)).
struct TableColumnBox {
  /// The style whose widths the columns take: the column's own, or its
  /// group's when the column's `width` is `auto`.
  var style: ComputedStyle
  var columns: Range<Int>

  /// Whether the columns are kept when no cell tells them apart: they have a
  /// width other than `auto` and zero.
  var hasWidth: Bool {
    switch style.width {
    case .auto: false
    case .lengthPercentage(.length(let pixels)): pixels > 0
    case .lengthPercentage(.percentage(let percent)): percent > 0
    default: true
    }
  }
}

extension [TableColumnBox] {
  /// Adds a `table-column` or `table-column-group`, after the columns already
  /// here. A group with columns in it stands for those; one without stands
  /// for as many as it spans.
  mutating func add(_ box: Box) {
    let members = box.children.filter { $0.tablePart == .tableColumn }
    guard box.tablePart == .tableColumnGroup, !members.isEmpty else {
      return add(box, style: box.style)
    }
    for member in members {
      add(member, style: member.style.width == .auto ? box.style : member.style)
    }
  }

  private mutating func add(_ box: Box, style: ComputedStyle) {
    let start = last?.columns.upperBound ?? 0
    append(TableColumnBox(style: style, columns: start..<(start + box.tableSpan.columns)))
  }
}
