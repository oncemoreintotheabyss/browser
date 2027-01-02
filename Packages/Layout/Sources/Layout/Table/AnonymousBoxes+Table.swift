import StyleOutput

extension AnonymousBoxes {
  /// A table or table part with the anonymous table objects CSS 2 adds
  /// (section 17.2.1): white space between table parts is removed, a run
  /// of children a table or row group cannot hold goes in an anonymous
  /// row, and a run a row cannot hold in an anonymous cell. Cells and
  /// captions are block containers, with their inline runs wrapped as any
  /// block container's are. ``wrappingTableParts(in:)`` adds the tables
  /// around parts that have none.
  static func fixingTable(_ box: Box) -> Box {
    switch box.tablePart {
    case .tableCell, .tableCaption:
      return wrappingInlineRuns(in: wrappingTableParts(in: box))
    case .tableRow:
      return wrapping(box, keeping: [.tableCell], in: .tableCell)
    case .tableRowGroup, .tableHeaderGroup, .tableFooterGroup:
      return wrapping(box, keeping: [.tableRow], in: .tableRow)
    case .tableColumn, .tableColumnGroup:
      // A group holds columns and nothing else; a column holds nothing.
      var columns = box
      columns.children = box.children.filter {
        box.tablePart == .tableColumnGroup && $0.tablePart == .tableColumn
      }
      return columns
    case .rubyBase, .rubyBaseContainer, .rubyText, .rubyTextContainer:
      // Laid out as inline boxes (`Display.laidOut`), so not met here.
      return box
    case nil:
      let parts: Set<DisplayInternal> = [
        .tableCaption, .tableColumn, .tableColumnGroup, .tableFooterGroup, .tableHeaderGroup,
        .tableRow, .tableRowGroup,
      ]
      return wrapping(box, keeping: parts, in: .tableRow).collapsingBorders()
    }
  }

  /// `box` with its white space between parts dropped, its children that
  /// are one of `parts` kept, and each run of the others put in an anonymous
  /// box of `wrapper`, itself fixed.
  ///
  /// An absolutely positioned child is one of the others, whose static
  /// position is then in an anonymous cell: "For the purposes of these rules,
  /// out-of-flow elements are represented as inline elements of zero width
  /// and height."
  /// ([CSS Tables 3, section 2.2.1](https://drafts.csswg.org/css-tables-3/#fixup-algorithm))
  private static func wrapping(
    _ box: Box, keeping parts: Set<DisplayInternal>, in wrapper: DisplayInternal
  ) -> Box {
    var result = box
    result.children = []
    var run: [Box] = []
    func endRun() {
      defer { run = [] }
      guard !run.allSatisfy(\.isCollapsibleWhiteSpace) else { return }
      var anonymous = Box(kind: .block, node: nil, style: ComputedStyle(inheritingFrom: box.style))
      anonymous.style.display = .layoutInternal(wrapper)
      anonymous.children = run
      result.children.append(fixingTable(anonymous))
    }
    for child in box.children {
      if let part = child.tablePart, parts.contains(part) {
        endRun()
        result.children.append(child)
      } else {
        run.append(child)
      }
    }
    endRun()
    return result
  }
}
