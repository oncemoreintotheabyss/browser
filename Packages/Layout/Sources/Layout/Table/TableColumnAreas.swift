import DisplayList
import StyleOutput

/// The areas of a table's columns and column groups, for its cells.
///
/// [CSS Tables 3, section 5.3.2](https://drafts.csswg.org/css-tables-3/#drawing-cell-backgrounds)
struct TableColumnAreas {
  /// The column groups, then the columns.
  let boxes: [TableColumnBox]
  let columns: TableTracks
  let direction: Direction

  /// The areas of the group and column `cell` starts in, as wide as they
  /// are. Their place down the page waits for every row
  /// (``stretch(_:from:to:)``). Nil when the table has no columns boxes, and
  /// so for all of its cells or none.
  func areas(for cell: TableCell) -> [TableColumnArea]? {
    guard !boxes.isEmpty else { return nil }
    return boxes.compactMap { box -> TableColumnArea? in
      guard let node = box.node, box.columns.contains(cell.columns.lowerBound) else { return nil }
      return TableColumnArea(
        node: node,
        rectangle: Rectangle(
          left: left(of: box.columns) - left(of: cell.columns), top: 0,
          width: columns.extent(of: box.columns), height: 0))
    }
  }

  private func left(of range: Range<Int>) -> Double {
    let start = columns.start(of: range.lowerBound)
    return direction == .rightToLeft
      ? columns.extent - start - columns.extent(of: range) : start
  }

  /// Makes the areas in the cells of `fragments`, a table's row groups and
  /// rows, go from `top` to `bottom`.
  static func stretch(_ fragments: inout [Fragment], from top: Double, to bottom: Double) {
    for index in fragments.indices {
      guard case .box(var box) = fragments[index] else { continue }
      let origin = box.borderBox.origin.y
      if let areas = box.tableColumns {
        box.tableColumns = areas.map {
          var area = $0
          area.rectangle.origin.y = top - origin
          area.rectangle.size.height = bottom - top
          return area
        }
      } else {
        stretch(&box.children, from: top - origin, to: bottom - origin)
      }
      fragments[index] = .box(box)
    }
  }
}
