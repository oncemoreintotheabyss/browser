import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// Tables with rows and cells that are layers of their own: what is under
/// such a part is painted with the table, and the part's own later.
@Suite struct TableLayerTests {
  private func part(
    _ display: Display, _ color: Color, _ configure: (inout ComputedStyle) -> Void = { _ in }
  ) -> ComputedStyle {
    style {
      $0.display = display
      $0.backgroundColor = .absolute(AbsoluteColor(color))
      configure(&$0)
    }
  }

  /// What a table with a red column, a green row, and two cells paints, the
  /// first cell blue and the second black, after the canvas and the table's
  /// own white.
  private func commands(
    row configureRow: (inout ComputedStyle) -> Void = { _ in },
    cell configureCell: (inout ComputedStyle) -> Void = { _ in }
  ) -> [Command] {
    var page = TestPage()
    let table = page.element(part(.box(outside: .block, inside: .table, isListItem: false), .white))
    let column = page.element(part(.layoutInternal(.tableColumn), red), in: table)
    let row = page.element(part(.layoutInternal(.tableRow), green, configureRow), in: table)
    let first = page.element(part(.layoutInternal(.tableCell), blue, configureCell), in: row)
    let second = page.element(part(.layoutInternal(.tableCell), .black), in: row)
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
    return Array(page.paint(root).dropFirst(2))
  }

  @Test func aPositionedCellHasItsColumnAndRowUnderIt() {
    #expect(
      commands(cell: { $0.position = .relative }) == [
        fill(5, 5, 40, 10, red),
        fill(5, 5, 40, 10, green),
        fill(55, 5, 40, 10, green),
        fill(55, 5, 40, 10, .black),
        fill(5, 5, 40, 10, blue),
      ])
  }

  @Test func aPositionedRowPaintsInItsCellsOverTheColumns() {
    #expect(
      commands(row: { $0.position = .relative }) == [
        fill(5, 5, 40, 10, red),
        fill(5, 5, 40, 10, green),
        fill(5, 5, 40, 10, blue),
        fill(55, 5, 40, 10, green),
        fill(55, 5, 40, 10, .black),
      ])
  }

  @Test func aPositionedCellInAPositionedRowHasTheRowUnderIt() {
    let both = commands(row: { $0.position = .relative }, cell: { $0.position = .relative })
    #expect(
      both == [
        fill(5, 5, 40, 10, red),
        fill(5, 5, 40, 10, green),
        fill(55, 5, 40, 10, green),
        fill(55, 5, 40, 10, .black),
        fill(5, 5, 40, 10, blue),
      ])
  }
}
