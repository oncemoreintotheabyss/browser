import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// What Layout put after the clamp point of a line-clamp container.
@Suite struct LineClampTests {
  private func text(_ node: StyledNodeID, _ text: String, left: Double) -> TextFragment {
    TextFragment(
      node: node, rectangle: Rectangle(left: left, top: 0, width: 16, height: 16),
      baseline: 12.8, text: text)
  }

  private func line(_ child: TextFragment, top: Double) -> LineFragment {
    LineFragment(
      rectangle: Rectangle(left: 0, top: top, width: 50, height: 16), baseline: 12.8,
      children: [.text(child)])
  }

  @Test func theEllipsisIsPaintedAndWhatComesAfterItIsNot() {
    var page = TestPage()
    let paragraph = page.element(style { _ in })
    let after = page.element(
      style {
        $0.backgroundColor = .absolute(AbsoluteColor(red))
        $0.position = .relative
      })
    var shown = line(text(paragraph, "a", left: 0), top: 0)
    shown.ellipsis = text(paragraph, "b", left: 16)
    var hidden = line(text(paragraph, "c", left: 0), top: 16)
    hidden.isSuppressed = true
    var hiddenBlock = block(after, 0, 32, 50, 16)
    hiddenBlock.isSuppressed = true
    let commands = page.paint(
      block(
        page.root, 0, 0, 100, 40,
        children: [
          .box(block(paragraph, 0, 0, 50, 16, children: [.line(shown), .line(hidden)])),
          .box(hiddenBlock),
        ]))
    let origins = commands.compactMap { command -> Point? in
      guard case .drawGlyphRun(let run) = command else { return nil }
      return run.origin
    }
    #expect(origins.map(\.x) == [0, 16])
    #expect(origins.allSatisfy { $0.y < 16 })
    #expect(commands.count == 3)
  }
}
