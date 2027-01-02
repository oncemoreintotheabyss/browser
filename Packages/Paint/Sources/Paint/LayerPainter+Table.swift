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
  ///
  /// A row, row group, or cell that is a layer of its own is painted later,
  /// whole. What is under it belongs to the layer around it, so it is
  /// painted there: a positioned cell's row, a positioned row's columns.
  mutating func paintTableBackgrounds(in placed: PlacedBox) {
    let part = tablePart(of: placed.box)
    let isLayerOfRows = part == .tableRow || part == .tableRowGroup
    paintCells(
      in: placed, of: part, under: isLayerOfRows ? [placed] : [], columns: !isLayerOfRows)
    paintCollapsedBorders(of: placed)
  }

  /// Whether the box is a table, or a row or row group.
  func holdsTableCells(_ box: BoxFragment) -> Bool {
    guard let node = box.node else { return false }
    let display = styledTree.style(of: node).display
    if case .box(_, .table, _) = display { return true }
    return isTrack(box)
  }

  /// Whether the box is a row or row group, whose cells paint its background.
  func isTrack(_ box: BoxFragment) -> Bool {
    let part = tablePart(of: box)
    return part == .tableRow || part == .tableRowGroup
  }

  /// Paints the cells in `placed`, a table, or the row group or row that
  /// `part` says, over the backgrounds of `tracks`, the outermost first, and
  /// with `columns` those of the columns under them. In a layer painted later
  /// (`isLater`), only those backgrounds are painted.
  private mutating func paintCells(
    in placed: PlacedBox, of part: DisplayInternal?, under tracks: [PlacedBox], columns: Bool,
    isLater: Bool = false
  ) {
    for child in placed.box.children {
      guard case .box(let box) = child, isInFlowBlock(box) || isPartInLayer(box) else { continue }
      let isLater = isLater || !isInFlowBlock(box)
      let childPlaced = PlacedBox(box: box, parentOrigin: placed.origin)
      // A box without a node is an anonymous cell in a row, and an
      // anonymous row anywhere else.
      let childPart = box.node == nil && part != .tableRow ? .tableRow : tablePart(of: box)
      if childPart == .tableRow || childPart == .tableRowGroup {
        let tracks = isLater ? tracks : tracks + [childPlaced]
        clipped(childPlaced) {
          $0.paintCells(
            in: childPlaced, of: childPart, under: tracks, columns: columns, isLater: isLater)
        }
        continue
      }
      for track in (columns ? childPlaced.columnTracks : []) + tracks {
        paintBackground(ofTrack: track, in: childPlaced)
      }
      if isLater { continue }
      paintDecorations(of: childPlaced)
      clipped(childPlaced) { $0.paintBlockBackgrounds(in: childPlaced) }
    }
  }

  /// The background of a column, row, or group of them in one of its cells:
  /// placed as the track's own, and painted in all of the cell.
  private mutating func paintBackground(ofTrack track: PlacedBox, in cell: PlacedBox) {
    guard cell.isTableCell(in: styledTree), cell.box.isHiddenEmptyCell != true,
      let node = track.box.node
    else { return }
    let style = styledTree.style(of: node)
    guard style.visibility == .visible else { return }
    let decorations = BoxDecorations(
      placed: track, style: style, snapping: snapping, styledTree: styledTree,
      textShaper: textShaper)
    append(decorations.background(filling: cell.borderBox))
  }

  /// Whether the box is a row, row group, or cell that is a layer of its own.
  /// An absolutely positioned box is none of them: its `display` is `block`.
  private func isPartInLayer(_ box: BoxFragment) -> Bool {
    isLayer(box) && (isTrack(box) || tablePart(of: box) == .tableCell)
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
