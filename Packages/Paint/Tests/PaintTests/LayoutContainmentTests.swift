import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// What `contain: layout` does to painting, from CSS Containment 2,
/// section 3.3: the box is a stacking context, and clips nothing.
@Suite struct LayoutContainmentTests {
  private func colored(_ color: Color, _ configure: (inout ComputedStyle) -> Void = { _ in })
    -> ComputedStyle
  {
    style {
      $0.backgroundColor = .absolute(AbsoluteColor(color))
      configure(&$0)
    }
  }

  /// The contained box paints after the positioned box before it, at level
  /// 0 in tree order, and its child overflows it unclipped.
  @Test func layoutContainmentMakesAStackingContextThatClipsNothing() {
    var page = TestPage()
    let positioned = page.element(colored(blue) { $0.position = .relative })
    let contained = page.element(colored(red) { $0.contain = Containment(layout: true) })
    let child = page.element(colored(green), in: contained)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(block(positioned, 0, 0, 10, 10)),
        .box(block(contained, 0, 10, 10, 10, children: [.box(block(child, 0, 0, 20, 20))])),
      ]
    )
    #expect(
      page.paint(root) == [
        whiteCanvas,
        fill(0, 0, 10, 10, blue),
        fill(0, 10, 10, 10, red),
        fill(0, 10, 20, 20, green),
      ]
    )
  }

  /// A table row is an internal table box, on which layout containment has
  /// no effect, so it stays in the normal flow under the positioned box.
  @Test func layoutContainmentDoesNothingOnATableRow() {
    var page = TestPage()
    let positioned = page.element(colored(blue) { $0.position = .relative })
    let row = page.element(
      colored(red) {
        $0.contain = Containment(layout: true)
        $0.display = .layoutInternal(.tableRow)
      })
    let cell = page.element(colored(green) { $0.display = .layoutInternal(.tableCell) }, in: row)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(block(positioned, 0, 0, 10, 10)),
        .box(block(row, 0, 10, 10, 10, children: [.box(block(cell, 0, 0, 10, 10))])),
      ]
    )
    #expect(
      page.paint(root) == [
        whiteCanvas,
        fill(0, 10, 10, 10, red),
        fill(0, 10, 10, 10, green),
        fill(0, 0, 10, 10, blue),
      ]
    )
  }
}
