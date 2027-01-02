import DisplayList
import Layout
import Paint
import StyleOutput
import Testing
import Typesetting

/// Lines `text-overflow` hides part of.
@Suite struct TextOverflowTests {
  /// How far a clip reaches where it is open.
  private static let far = 1_000_000.0

  private let inlineBlock = Display.box(outside: .inline, inside: .flowRoot, isListItem: false)

  private func colored(
    _ color: Color, _ configure: (inout ComputedStyle) -> Void
  ) -> ComputedStyle {
    style {
      $0.backgroundColor = .absolute(AbsoluteColor(color))
      configure(&$0)
    }
  }

  private func clip(from left: Double, to right: Double, lineTop: Double) -> Command {
    .pushClip(
      rectangle: Rectangle(
        left: left, top: lineTop - Self.far, width: right - left, height: 2 * Self.far))
  }

  private func box(_ node: StyledNodeID, _ left: Double) -> Fragment {
    .box(
      BoxFragment(
        kind: .atomicInline, node: node,
        borderBox: Rectangle(left: left, top: 0, width: 20, height: 10)))
  }

  private func line(_ children: [Fragment], _ truncation: LineTruncation) -> Fragment {
    .line(
      LineFragment(
        rectangle: Rectangle(left: 0, top: 0, width: 50, height: 20), baseline: 16,
        children: children, truncation: truncation))
  }

  @Test func theHiddenPartIsClippedAndTheEllipsisIsNot() throws {
    var page = TestPage()
    let paragraph = page.element(style { $0.color = AbsoluteColor(blue) })
    let first = page.element(colored(red) { $0.display = inlineBlock }, in: paragraph)
    let mark = TextFragment(
      node: paragraph, rectangle: Rectangle(left: 30, top: 2, width: 16, height: 16),
      baseline: 12.8, text: "X")
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(
          block(
            paragraph, 4, 10, 50, 20,
            children: [line([box(first, 20)], LineTruncation(right: 30, marks: [mark]))]))
      ])
    let commands = page.paint(root)
    #expect(
      commands.prefix(4) == [
        whiteCanvas, clip(from: -Self.far, to: 34, lineTop: 10), fill(24, 10, 20, 10, red),
        .popClip,
      ])
    guard case .drawGlyphRun(let run) = try #require(commands.last) else {
      Issue.record("The ellipsis is not drawn last")
      return
    }
    #expect(run.origin.x == 34)
    #expect(run.color == blue)
  }

  /// A positioned box on the line is painted later, and hidden all the same.
  @Test func aPositionedBoxIsClippedToTheVisiblePart() {
    var page = TestPage()
    let paragraph = page.element(style { _ in })
    let positioned = page.element(
      colored(red) {
        $0.display = inlineBlock
        $0.position = .relative
      }, in: paragraph)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(
          block(
            paragraph, 4, 10, 50, 20,
            children: [line([box(positioned, 20)], LineTruncation(left: 5, right: 30))]))
      ])
    #expect(
      page.paint(root) == [
        whiteCanvas, clip(from: 9, to: 34, lineTop: 10), fill(24, 10, 20, 10, red), .popClip,
      ])
  }
}
