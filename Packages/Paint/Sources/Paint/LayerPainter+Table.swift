import DisplayList
import Layout
import StyleOutput

extension LayerPainter {
  /// Step 3 inside a table, row group, or row: the backgrounds of its cells
  /// and captions, and its collapsed borders over them.
  ///
  /// Columns and rows, and groups of them, paint nothing themselves. Each
  /// cell paints the backgrounds of those it starts in under its own
  /// ([CSS Tables 3, section 5.3.2](https://drafts.csswg.org/css-tables-3/#drawing-cell-backgrounds)),
  /// so the table's shows in the gaps between cells, and a cell that spans
  /// into other rows keeps its first row's.
  mutating func paintTableBackgrounds(in placed: PlacedBox) {
    paintCells(in: placed, of: tablePart(of: placed.box), under: [])
    paintCollapsedBorders(of: placed)
  }

  /// Whether the box is a table, or a part of one that holds rows.
  func holdsTableRows(_ box: BoxFragment) -> Bool {
    guard let node = box.node else { return false }
    let display = styledTree.style(of: node).display
    if case .box(_, .table, _) = display { return true }
    return tablePart(of: box) == .tableRowGroup
  }

  /// Paints the cells in `placed`, a table, or the row group or row that
  /// `part` says, over the backgrounds of `tracks`, the outermost first.
  private mutating func paintCells(
    in placed: PlacedBox, of part: DisplayInternal?, under tracks: [PlacedBox]
  ) {
    for child in placed.box.children {
      guard case .box(let box) = child, isInFlowBlock(box) else { continue }
      let childPlaced = PlacedBox(box: box, parentOrigin: placed.origin)
      // A box without a node is an anonymous cell in a row, and an
      // anonymous row anywhere else.
      let childPart = box.node == nil && part != .tableRow ? .tableRow : tablePart(of: box)
      if childPart == .tableRow || childPart == .tableRowGroup {
        clipped(childPlaced) {
          $0.paintCells(in: childPlaced, of: childPart, under: tracks + [childPlaced])
        }
        continue
      }
      for track in childPlaced.columnTracks + tracks {
        paintBackground(ofTrack: track, in: childPlaced)
      }
      paintDecorations(of: childPlaced)
      clipped(childPlaced) { $0.paintBlockBackgrounds(in: childPlaced) }
    }
  }

  /// The background of a column, row, or group of them in one of its cells:
  /// placed as the track's own, and painted in all of the cell.
  private mutating func paintBackground(ofTrack track: PlacedBox, in cell: PlacedBox) {
    guard cell.isTableCell(in: styledTree), let node = track.box.node else { return }
    let style = styledTree.style(of: node)
    guard style.visibility == .visible else { return }
    let decorations = BoxDecorations(
      placed: track, style: style, snapping: snapping, styledTree: styledTree,
      textShaper: textShaper)
    append(decorations.background(filling: cell.borderBox))
  }

  /// `box`'s part in its table, the three kinds of row group as one, or nil
  /// for a table and anything else.
  private func tablePart(of box: BoxFragment) -> DisplayInternal? {
    guard let node = box.node,
      case .layoutInternal(let part) = styledTree.style(of: node).display
    else { return nil }
    switch part {
    case .tableFooterGroup, .tableHeaderGroup, .tableRowGroup: return .tableRowGroup
    default: return part
    }
  }
}

extension PlacedBox {
  /// The column group and column a cell starts in.
  fileprivate var columnTracks: [PlacedBox] {
    (box.tableColumns ?? []).map {
      PlacedBox(
        box: BoxFragment(kind: .block, node: $0.node, borderBox: $0.rectangle),
        parentOrigin: origin)
    }
  }

  /// Whether this is a cell, an anonymous one included, and not a caption.
  fileprivate func isTableCell(in tree: StyledTree) -> Bool {
    guard let node = box.node else { return true }
    return tree.style(of: node).display != .layoutInternal(.tableCaption)
  }
}
