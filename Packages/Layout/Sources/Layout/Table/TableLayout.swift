import DisplayList
import StyleOutput

/// Lays out a table's rows, each cell in
/// its column at the column's width, each row as tall as its tallest cell.
///
/// [CSS 2, chapter 17](https://drafts.csswg.org/css2/#tables)
///
/// The table itself is sized as a block box is, its width by
/// `BlockWidth.resolvedTable`; this places what is inside its content box,
/// as `BlockLayout.layoutContents` does for flow layout. Rows and row
/// groups get fragments of their own, so their backgrounds are painted
/// under the cells. `border-spacing` goes around every cell; a row reaches
/// from its first cell to its last, without the spacing around them. The
/// captions go around the table's border (``TableCaptions``).
struct TableLayout {
  let blockLayout: BlockLayout
  let table: Box
  /// The table's content box.
  let inside: ContainingBlock

  func layout(contentOrigin: Point) -> BlockContents {
    let grid = TableGrid(table: table)
    let columns =
      table.hasFixedTableLayout
      ? FixedTableColumns(table: table).tracks(in: inside.width)
      : TableColumns(table: table, measurer: blockLayout.measurer).tracks(in: inside.width)
    let columnAreas = TableColumnAreas(
      boxes: grid.ownColumnGroups + grid.ownColumns, columns: columns,
      direction: table.style.direction)
    var contents = BlockContents()
    var top = 0.0
    var rowEdges = [contentOrigin.y]
    let spacing = table.cellSpacing
    if grid.groups.contains(where: { !$0.rows.isEmpty }) { top += spacing.vertical }
    for group in grid.groups {
      let rows = TableRows(layout: self, columns: columns, columnAreas: columnAreas)
        .layout(group.rows)
      let origin = Point(x: contentOrigin.x + spacing.horizontal, y: contentOrigin.y + top)
      if contents.tableBaseline == nil {
        contents.tableBaseline = rows.baseline.map { origin.y + $0 }
      }
      for height in rows.rowHeights { rowEdges.append((rowEdges.last ?? 0) + height) }
      if !group.rows.isEmpty { top += rows.height + spacing.vertical }
      guard let groupBox = group.box else {
        contents.fragments += rows.fragments.map {
          moved($0, by: origin)
        }
        continue
      }
      let fragment = BoxFragment(
        kind: .block, node: groupBox.node,
        borderBox: Rectangle(
          origin: origin, size: Size(width: columns.extent, height: rows.height)),
        children: rows.fragments)
      contents.fragments.append(.box(fragment))
    }
    contents.collapsedBorders = table.collapsedBorders?.pieces(
      columnEdges: columnEdges(columns).map { $0 + contentOrigin.x }, rowEdges: rowEdges)
    if !columnAreas.boxes.isEmpty {
      TableColumnAreas.stretch(
        &contents.fragments, from: contentOrigin.y + spacing.vertical,
        to: contentOrigin.y + top - spacing.vertical)
    }
    contents.height = top
    contents.hasInFlowChildren = !contents.fragments.isEmpty
    contents.hasOnlyCollapsedThroughChildren = contents.fragments.isEmpty
    return contents
  }

  /// The lines before each column and after the last, from the left of the
  /// first slot, in a table with no spacing between them.
  private func columnEdges(_ columns: TableTracks) -> [Double] {
    let edges = (0...columns.sizes.count).map { columns.start(of: $0) }
    return table.style.direction == .rightToLeft ? edges.map { columns.extent - $0 } : edges
  }

  private func moved(_ fragment: Fragment, by offset: Point) -> Fragment {
    guard case .box(var box) = fragment else { return fragment }
    box.borderBox.origin.x += offset.x
    box.borderBox.origin.y += offset.y
    return .box(box)
  }
}
