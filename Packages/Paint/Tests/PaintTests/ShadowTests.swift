import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// Box and text shadows, in painting order.
@Suite struct ShadowTests {
  @Test func outerShadowsGoUnderTheBackgroundAndInnerOnesOverIt() {
    var page = TestPage()
    let node = page.element(
      style {
        $0.color = AbsoluteColor(blue)
        $0.backgroundColor = .absolute(AbsoluteColor(red))
        $0.boxShadow = [
          Shadow(offsetX: 1, offsetY: 2, blur: 3, spread: 4),
          Shadow(offsetX: 0, offsetY: 0, color: .absolute(AbsoluteColor(green)), isInset: true),
          Shadow(offsetX: 5, offsetY: 5),
        ]
      })
    let root = block(page.root, 0, 0, 100, 50, children: [.box(block(node, 10, 10, 30, 20))])
    let box = RoundedRectangle(rectangle: Rectangle(left: 10, top: 10, width: 30, height: 20))

    #expect(
      page.paint(root) == [
        whiteCanvas,
        .drawBoxShadow(
          boxShadow: BoxShadow(
            box: box, offset: Point(x: 5, y: 5), blur: 0, spread: 0, color: blue, isInset: false)),
        .drawBoxShadow(
          boxShadow: BoxShadow(
            box: box, offset: Point(x: 1, y: 2), blur: 3, spread: 4, color: blue, isInset: false)),
        fill(10, 10, 30, 20, red),
        .drawBoxShadow(
          boxShadow: BoxShadow(
            box: box, offset: .zero, blur: 0, spread: 0, color: green, isInset: true)),
      ])
  }

  @Test func textShadowsGoUnderTheTextLastFirst() {
    var page = TestPage()
    let paragraph = page.element(
      style {
        $0.color = AbsoluteColor(blue)
        $0.textShadow = [
          Shadow(offsetX: 1, offsetY: 1),
          Shadow(offsetX: 2, offsetY: 2, color: .absolute(AbsoluteColor(red))),
        ]
      })
    let text = page.text("a", in: paragraph)
    let fragment = TextFragment(
      node: text, rectangle: Rectangle(left: 0, top: 0, width: 16, height: 16), baseline: 13,
      text: "a")
    let line = LineFragment(
      rectangle: Rectangle(left: 0, top: 0, width: 100, height: 16), baseline: 13,
      children: [.text(fragment)])
    let root = block(
      page.root, 0, 0, 100, 50,
      children: [.box(block(paragraph, 0, 0, 100, 16, children: [.line(line)]))])

    let commands = Array(page.paint(root).dropFirst())

    guard commands.count == 3, case .drawTextShadow(let run, let last) = commands[0],
      case .drawTextShadow(_, let first) = commands[1], case .drawGlyphRun(let glyphs) = commands[2]
    else {
      Issue.record("expected two shadows and the text: \(commands)")
      return
    }
    #expect(run == glyphs)
    #expect(last == TextShadow(offset: Point(x: 2, y: 2), blur: 0, color: red))
    #expect(first == TextShadow(offset: Point(x: 1, y: 1), blur: 0, color: blue))
  }
}
