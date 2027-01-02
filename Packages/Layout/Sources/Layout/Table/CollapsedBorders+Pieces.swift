import DisplayList
import StyleOutput

extension CollapsedBorders {
  /// The pieces to paint, in order, for a table whose lines between columns
  /// are at `columnEdges` and between rows at `rowEdges`, from the top and the
  /// left. What is alike along a line is one piece, so that dashes run on
  /// across cells.
  ///
  /// Where pieces meet, a border that wins over another is painted over it.
  /// A piece that ends at a line with borders on both sides of it stops at
  /// their edge, unless it wins over them; at any other end it reaches across,
  /// to fill the corner.
  func pieces(columnEdges: [Double], rowEdges: [Double]) -> [CollapsedBorderPiece] {
    var lines: [Line] = []
    for (line, borders) in columnLines.enumerated() {
      lines += Self.lines(borders, axis: .vertical, line: line, crossing: rowLines)
    }
    for (line, borders) in rowLines.enumerated() {
      lines += Self.lines(borders, axis: .horizontal, line: line, crossing: columnLines)
    }
    return Self.inPaintOrder(lines).map {
      $0.piece(columnEdges: columnEdges, rowEdges: rowEdges)
    }
  }

  /// The pieces with the winning borders last. Sorting keeps the order of
  /// those that tie.
  private static func inPaintOrder(_ lines: [Line]) -> [Line] {
    lines.enumerated().sorted { first, second in
      if second.element.border.wins(over: first.element.border) { return true }
      if first.element.border.wins(over: second.element.border) { return false }
      return first.offset < second.offset
    }.map(\.element)
  }

  /// The runs of borders alike along one line.
  private static func lines(
    _ borders: [CollapsedBorder], axis: CollapsedBorderPiece.Axis, line: Int,
    crossing: [[CollapsedBorder]]
  ) -> [Line] {
    var lines: [Line] = []
    var start = 0
    while start < borders.count {
      let border = borders[start]
      let end = borders[start...].firstIndex { $0 != border } ?? borders.count
      if border.isVisible {
        lines.append(
          Line(
            axis: axis, line: line, span: start..<end, border: border,
            startReach: reach(of: border, at: line, crossing: crossing[start]),
            endReach: reach(of: border, at: line, crossing: crossing[end])))
      }
      start = end
    }
    return lines
  }

  /// How far past the middle of a crossing line a piece ending there goes:
  /// less than 0 when it stops short. `crossing` are that line's borders,
  /// and `line` the place on it where the piece ends.
  private static func reach(
    of border: CollapsedBorder, at line: Int, crossing: [CollapsedBorder]
  ) -> Double {
    let before = line > 0 ? crossing[line - 1] : CollapsedBorder()
    let after = line < crossing.count ? crossing[line] : CollapsedBorder()
    let isCrossed =
      before.isVisible && after.isVisible && !border.wins(over: before)
      && !border.wins(over: after)
    if isCrossed { return -min(before.width, after.width) / 2 }
    return max(before.width, after.width) / 2
  }

  private struct Line {
    var axis: CollapsedBorderPiece.Axis
    var line: Int
    var span: Range<Int>
    var border: CollapsedBorder
    var startReach: Double
    var endReach: Double

    func piece(columnEdges: [Double], rowEdges: [Double]) -> CollapsedBorderPiece {
      let isHorizontal = axis == .horizontal
      let (along, across) = isHorizontal ? (columnEdges, rowEdges) : (rowEdges, columnEdges)
      // From right to left the edges go down from the first.
      let first = along[span.lowerBound]
      let last = along[span.upperBound]
      let near = first <= last ? first - startReach : last - endReach
      let far = first <= last ? last + endReach : first + startReach
      let side = across[line] - border.width / 2
      let rectangle =
        isHorizontal
        ? Rectangle(left: near, top: side, width: far - near, height: border.width)
        : Rectangle(left: side, top: near, width: border.width, height: far - near)
      return CollapsedBorderPiece(
        axis: axis, rectangle: rectangle, style: border.style, color: border.color)
    }
  }
}

extension CollapsedBorder {
  var isVisible: Bool { width > 0 && style != .hidden && style != .none }
}
