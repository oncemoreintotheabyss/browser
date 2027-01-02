import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// A table whose borders collapse: it paints them once, over its cells'
/// backgrounds (CSS 2, section 17.6.2), and neither it nor its cells paint
/// the borders of their own styles.
@Suite struct CollapsedBorderTests {
  private func commands(_ pieces: [CollapsedBorderPiece]) -> [Command] {
    var page = TestPage()
    let bordered: (inout ComputedStyle) -> Void = {
      $0.borderLeftStyle = .solid
      $0.borderLeftWidth = 4
      $0.borderLeftColor = .absolute(AbsoluteColor(red))
    }
    let table = page.element(
      style {
        $0.display = .box(outside: .block, inside: .table, isListItem: false)
        bordered(&$0)
      })
    let row = page.element(style { $0.display = .layoutInternal(.tableRow) }, in: table)
    let cell = page.element(
      style {
        $0.display = .layoutInternal(.tableCell)
        $0.backgroundColor = .absolute(AbsoluteColor(green))
        bordered(&$0)
      }, in: row)
    let half = EdgeSizes(top: 0, right: 0, bottom: 0, left: 2)
    var cellFragment = block(cell, 0, 0, 58, 20, border: half)
    cellFragment.collapsedBorders = []
    let rowFragment = block(row, 2, 0, 58, 20, children: [.box(cellFragment)])
    var fragment = block(table, 10, 10, 60, 20, border: half, children: [.box(rowFragment)])
    fragment.collapsedBorders = pieces
    return page.paint(block(page.root, 0, 0, 100, 50, children: [.box(fragment)]))
  }

  @Test func theTablePaintsItsPiecesOverItsCells() {
    let pieces = [
      CollapsedBorderPiece(
        axis: .vertical, rectangle: Rectangle(left: 0, top: 0, width: 4, height: 20),
        style: .solid, color: AbsoluteColor(blue)),
      CollapsedBorderPiece(
        axis: .horizontal, rectangle: Rectangle(left: 0, top: 18, width: 60, height: 2),
        style: .dashed, color: AbsoluteColor(red)),
    ]
    let vertical = Border(
      outline: RoundedRectangle(rectangle: Rectangle(left: 10, top: 10, width: 4, height: 20)),
      top: .none, right: .none, bottom: .none,
      left: BorderEdge(width: 4, color: blue, style: .solid))
    let horizontal = Border(
      outline: RoundedRectangle(rectangle: Rectangle(left: 10, top: 28, width: 60, height: 2)),
      top: BorderEdge(width: 2, color: red, style: .dashed), right: .none, bottom: .none,
      left: .none)
    #expect(
      commands(pieces) == [
        whiteCanvas, fill(12, 10, 58, 20, green), .drawBorder(border: vertical),
        .drawBorder(border: horizontal),
      ])
  }

  @Test(arguments: [(LineStyle.inset, BorderStyle.ridge), (.outset, .groove)])
  func insetAndOutsetAreRidgeAndGroove(css: LineStyle, painted: BorderStyle) {
    let piece = CollapsedBorderPiece(
      axis: .vertical, rectangle: Rectangle(left: 0, top: 0, width: 4, height: 20), style: css,
      color: AbsoluteColor(blue))
    guard case .drawBorder(let border) = commands([piece]).last else {
      Issue.record("No border")
      return
    }
    #expect(border.left.style == painted)
  }
}
