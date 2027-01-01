import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// A table with captions: its fragment is the wrapper box, and `tableGrid`
/// the box with the border (CSS Tables 3, sections 2.1.1 and 3.6.1).
@Suite struct TableCaptionTests {
  /// A table 60 by 40 at (10, 10), whose bordered box is the 20 pixels below
  /// a caption as tall, which is red and sticks out on the right.
  private func commands(_ configure: @escaping (inout ComputedStyle) -> Void) -> [Command] {
    var page = TestPage()
    let table = page.element(
      style {
        $0.display = .box(outside: .block, inside: .table, isListItem: false)
        $0.backgroundColor = .absolute(AbsoluteColor(green))
        configure(&$0)
      })
    let caption = page.element(
      style {
        $0.display = .layoutInternal(.tableCaption)
        $0.backgroundColor = .absolute(AbsoluteColor(red))
      }, in: table)
    var fragment = block(table, 10, 10, 60, 40, children: [.box(block(caption, 0, 0, 80, 20))])
    fragment.tableGrid = Rectangle(left: 0, top: 20, width: 60, height: 20)
    return page.paint(block(page.root, 0, 0, 100, 50, children: [.box(fragment)]))
  }

  @Test func theBackgroundLeavesOutTheCaption() {
    #expect(
      commands { _ in } == [whiteCanvas, fill(10, 30, 60, 20, green), fill(10, 10, 80, 20, red)])
  }

  @Test func overflowClipsToTheWrapperBox() {
    let commands = commands {
      $0.overflowX = .hidden
      $0.overflowY = .hidden
    }
    let wrapper = Rectangle(left: 10, top: 10, width: 60, height: 40)
    #expect(commands.contains(.pushClip(rectangle: wrapper)))
  }
}
