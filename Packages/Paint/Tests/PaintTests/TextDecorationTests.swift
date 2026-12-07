import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// Underlines, overlines, and line-throughs, with the fake shaper's Ahem
/// metrics: at 16 pixels, ascent 12.8, x-height 12.8, an underline 1.6
/// below the baseline and 1 thick.
@Suite struct TextDecorationTests {
  /// A paragraph with one 32-pixel-wide text fragment at (0, 0) whose
  /// baseline is at 13 (12.8 snapped).
  private func paint(
    _ page: inout TestPage,
    text node: StyledNodeID,
    under paragraph: StyledNodeID
  ) -> [Command] {
    let text = TextFragment(
      node: node,
      rectangle: Rectangle(left: 0, top: 0, width: 32, height: 16),
      baseline: 12.8,
      text: "ab"
    )
    let line = LineFragment(
      rectangle: Rectangle(left: 0, top: 0, width: 100, height: 16),
      baseline: 12.8,
      children: [.text(text)]
    )
    let root = block(
      page.root, 0, 0, 100, 50,
      children: [.box(block(paragraph, 0, 0, 100, 16, children: [.line(line)]))])
    return Array(page.paint(root).dropFirst())
  }

  private func isText(_ command: Command) -> Bool {
    if case .drawGlyphRun = command { return true }
    return false
  }

  @Test func underlineIsUnderTheTextInTheTextsColor() {
    var page = TestPage()
    let paragraph = page.element(
      style {
        $0.color = AbsoluteColor(blue)
        $0.textDecorationLine = TextDecorationLine(underline: true)
      })
    let text = page.text("ab", in: paragraph)

    let commands = paint(&page, text: text, under: paragraph)

    // Centered 1.6 below the baseline at 13: 14.1 to 15.1, snapped to 14
    // and 15.
    #expect(commands.first == fill(0, 14, 32, 1, blue))
    #expect(commands.count == 2)
    #expect(isText(commands[1]))
  }

  @Test func lineThroughIsOverTheTextAndOverlineAtTheAscent() {
    var page = TestPage()
    let paragraph = page.element(
      style {
        $0.textDecorationLine = TextDecorationLine(overline: true, lineThrough: true)
        $0.textDecorationColor = .absolute(AbsoluteColor(red))
      })
    let text = page.text("ab", in: paragraph)

    let commands = paint(&page, text: text, under: paragraph)

    #expect(commands.count == 3)
    // Overline: its top at the ascent, 13 - 12.8 = 0.2, snapped to 0.
    #expect(commands[0] == fill(0, 0, 32, 1, red))
    #expect(isText(commands[1]))
    // Line-through: centered half the x-height above the baseline, 6.6.
    #expect(commands[2] == fill(0, 6, 32, 1, red))
  }

  @Test func decorationsPropagateFromAncestorsInTheirOwnColorsOutermostFirst() {
    var page = TestPage()
    let paragraph = page.element(
      style {
        $0.textDecorationLine = TextDecorationLine(underline: true)
        $0.textDecorationColor = .absolute(AbsoluteColor(red))
        $0.textUnderlineOffset = .length(4)
      })
    let span = page.element(
      style {
        $0.textDecorationLine = TextDecorationLine(underline: true)
        $0.textDecorationColor = .absolute(AbsoluteColor(green))
      }, in: paragraph)
    let text = page.text("ab", in: span)

    let commands = paint(&page, text: text, under: paragraph)

    #expect(commands[0] == fill(0, 18, 32, 1, red))
    #expect(commands[1] == fill(0, 14, 32, 1, green))
  }

  @Test func decorationsStopAtAnInlineBlock() {
    var page = TestPage()
    let paragraph = page.element(
      style { $0.textDecorationLine = TextDecorationLine(underline: true) })
    let inlineBlock = page.element(
      style { $0.display = .inlineBlock }, in: paragraph)
    let text = page.text("ab", in: inlineBlock)

    let commands = paint(&page, text: text, under: paragraph)

    #expect(commands.count == 1)
    #expect(isText(commands[0]))
  }

  @Test func thicknessDoubleAndDottedStyles() {
    var page = TestPage()
    let paragraph = page.element(
      style {
        $0.textDecorationLine = TextDecorationLine(underline: true)
        $0.textDecorationStyle = .double
        $0.textDecorationThickness = .length(2)
        $0.textDecorationColor = .absolute(AbsoluteColor(red))
      })
    let dotted = page.element(
      style {
        $0.textDecorationLine = TextDecorationLine(lineThrough: true)
        $0.textDecorationStyle = .dotted
        $0.textDecorationColor = .absolute(AbsoluteColor(blue))
      }, in: paragraph)
    let text = page.text("ab", in: dotted)

    let commands = paint(&page, text: text, under: paragraph)

    // Double: two 2-pixel bands centered at 14.6 - 2 and 14.6 + 2.
    #expect(commands[0] == fill(0, 12, 32, 2, red))
    #expect(commands[1] == fill(0, 16, 32, 2, red))
    let dots = Border(
      outline: RoundedRectangle(rectangle: Rectangle(left: 0, top: 6, width: 32, height: 1)),
      top: BorderEdge(width: 1, color: blue, style: .dotted),
      right: .none, bottom: .none, left: .none)
    #expect(commands.last == .drawBorder(border: dots))
  }
}
