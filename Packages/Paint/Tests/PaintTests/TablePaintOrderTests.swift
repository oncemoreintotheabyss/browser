import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// The layers of a table, each of whose cells paints the backgrounds of its
/// columns and rows (CSS Tables 3, section 5.3.2).
@Suite struct TablePaintOrderTests {
  private func part(_ display: Display, _ color: Color) -> ComputedStyle {
    style {
      $0.display = display
      $0.backgroundColor = .absolute(AbsoluteColor(color))
    }
  }

  @Test func rowsPaintUnderACellThatSpansIntoThem() {
    var page = TestPage()
    let table = page.element(
      part(.box(outside: .block, inside: .table, isListItem: false), .white))
    let group = page.element(part(.layoutInternal(.tableRowGroup), red), in: table)
    let firstRow = page.element(part(.layoutInternal(.tableRow), green), in: group)
    let spanning = page.element(part(.layoutInternal(.tableCell), blue), in: firstRow)
    let inCell = page.element(part(.block, .white), in: spanning)
    let secondRow = page.element(part(.layoutInternal(.tableRow), .black), in: group)
    let rows: [Fragment] = [
      .box(
        block(
          firstRow, 0, 0, 100, 10,
          children: [
            .box(block(spanning, 0, 0, 50, 20, children: [.box(block(inCell, 0, 0, 5, 5))]))
          ])),
      .box(block(secondRow, 0, 10, 100, 10)),
    ]
    let root = block(
      page.root, 0, 0, 100, 20,
      children: [
        .box(
          block(
            table, 0, 0, 100, 20, children: [.box(block(group, 0, 0, 100, 20, children: rows))]))
      ]
    )
    #expect(
      page.paint(root) == [
        whiteCanvas,
        fill(0, 0, 100, 20, .white),
        fill(0, 0, 50, 20, red),
        fill(0, 0, 50, 20, green),
        fill(0, 0, 50, 20, blue),
        fill(0, 0, 5, 5, .white),
      ]
    )
  }

  @Test func cellsPaintTheirColumnsUnderTheirRowsAndLeaveTheGaps() {
    var page = TestPage()
    let table = page.element(
      part(.box(outside: .block, inside: .table, isListItem: false), .white))
    let column = page.element(part(.layoutInternal(.tableColumn), red), in: table)
    let row = page.element(part(.layoutInternal(.tableRow), green), in: table)
    let transparent = Color(red: 0, green: 0, blue: 0, alpha: 0)
    let first = page.element(part(.layoutInternal(.tableCell), transparent), in: row)
    let second = page.element(part(.layoutInternal(.tableCell), blue), in: row)
    var firstCell = block(first, 0, 0, 40, 10)
    firstCell.tableColumns = [
      TableColumnArea(node: column, rectangle: Rectangle(left: 0, top: 0, width: 40, height: 10))
    ]
    let cells: [Fragment] = [.box(firstCell), .box(block(second, 50, 0, 40, 10))]
    let root = block(
      page.root, 0, 0, 100, 20,
      children: [
        .box(
          block(table, 0, 0, 100, 20, children: [.box(block(row, 5, 5, 90, 10, children: cells))]))
      ]
    )
    #expect(
      page.paint(root) == [
        whiteCanvas,
        fill(0, 0, 100, 20, .white),
        fill(5, 5, 40, 10, red),
        fill(5, 5, 40, 10, green),
        fill(55, 5, 40, 10, green),
        fill(55, 5, 40, 10, blue),
      ]
    )
  }

  /// `empty-cells: hide` (CSS Tables 3, section 5.2).
  @Test func aHiddenEmptyCellShowsTheTable() {
    var page = TestPage()
    let table = page.element(
      part(.box(outside: .block, inside: .table, isListItem: false), .white))
    let row = page.element(part(.layoutInternal(.tableRow), green), in: table)
    let cell = page.element(part(.layoutInternal(.tableCell), blue), in: row)
    var hidden = block(cell, 0, 0, 40, 10)
    hidden.isHiddenEmptyCell = true
    let root = block(
      page.root, 0, 0, 100, 20,
      children: [
        .box(
          block(
            table, 0, 0, 100, 20,
            children: [.box(block(row, 5, 5, 90, 10, children: [.box(hidden)]))]))
      ]
    )
    #expect(page.paint(root) == [whiteCanvas, fill(0, 0, 100, 20, .white)])
  }
}
