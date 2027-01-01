import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// The layers of a table (CSS 2, section 17.5.1).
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
        fill(0, 0, 100, 20, red),
        fill(0, 0, 100, 10, green),
        fill(0, 10, 100, 10, .black),
        fill(0, 0, 50, 20, blue),
        fill(0, 0, 5, 5, .white),
      ]
    )
  }
}
