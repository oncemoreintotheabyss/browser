import Layout
import StyleOutput

extension LayerPainter {
  /// Step 3 inside a table, row group, or row: the backgrounds of row groups,
  /// then those of rows, then the cells
  /// ([CSS 2, section 17.5.1](https://drafts.csswg.org/css2/#table-layers)),
  /// so that no row's background is over a cell that spans into it from a row
  /// above.
  mutating func paintTableBackgrounds(in placed: PlacedBox) {
    for part in [DisplayInternal.tableRowGroup, .tableRow, .tableCell] {
      paintTableLayer(part, in: placed)
    }
    paintCollapsedBorders(of: placed)
  }

  /// Whether the box is a table, or a part of one that holds rows.
  func holdsTableRows(_ box: BoxFragment) -> Bool {
    guard let node = box.node else { return false }
    let display = styledTree.style(of: node).display
    if case .box(_, .table, _) = display { return true }
    return tableLayer(of: box) == .tableRowGroup
  }

  /// Paints the boxes of one layer of the table `placed` is in or is:
  /// captions, and anything else, go with the cells.
  private mutating func paintTableLayer(_ part: DisplayInternal, in placed: PlacedBox) {
    for child in placed.box.children {
      guard case .box(let box) = child, isInFlowBlock(box) else { continue }
      let childPlaced = PlacedBox(box: box, parentOrigin: placed.origin)
      let layer = tableLayer(of: box)
      if layer == part {
        paintDecorations(of: childPlaced)
      }
      if layer == .tableCell {
        guard part == .tableCell else { continue }
        clipped(childPlaced) { $0.paintBlockBackgrounds(in: childPlaced) }
      } else {
        clipped(childPlaced) { $0.paintTableLayer(part, in: childPlaced) }
      }
    }
  }

  /// The layer a box in a table is painted in. A box without a node is an
  /// anonymous row or cell, which has nothing of its own to paint.
  private func tableLayer(of box: BoxFragment) -> DisplayInternal {
    guard let node = box.node else { return .tableRow }
    guard case .layoutInternal(let part) = styledTree.style(of: node).display else {
      return .tableCell
    }
    switch part {
    case .tableFooterGroup, .tableHeaderGroup, .tableRowGroup: return .tableRowGroup
    case .tableRow: return .tableRow
    default: return .tableCell
    }
  }
}
