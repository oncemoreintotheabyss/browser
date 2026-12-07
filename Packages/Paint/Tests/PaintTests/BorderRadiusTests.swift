import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// Rounded backgrounds, borders, and clips: CSS Backgrounds 3, section 5.
@Suite struct BorderRadiusTests {
  private func rounded(
    _ rectangle: Rectangle,
    _ topLeft: Size,
    _ topRight: Size,
    _ bottomRight: Size,
    _ bottomLeft: Size
  ) -> RoundedRectangle {
    RoundedRectangle(
      rectangle: rectangle, topLeft: topLeft, topRight: topRight, bottomRight: bottomRight,
      bottomLeft: bottomLeft)
  }

  @Test func backgroundIsARoundedFillWithPercentagesOfTheBorderBox() {
    var page = TestPage()
    let node = page.element(
      style {
        $0.backgroundColor = .absolute(AbsoluteColor(red))
        $0.borderTopLeftRadius = CornerRadius(.length(pixels: 5))
        $0.borderBottomRightRadius = CornerRadius(
          horizontal: .percentage(percent: 10), vertical: .percentage(percent: 50))
      })
    let root = block(page.root, 0, 0, 100, 50, children: [.box(block(node, 0, 0, 40, 20))])
    let box = Rectangle(left: 0, top: 0, width: 40, height: 20)

    let expected = Command.fillRoundedRectangle(
      roundedRectangle: rounded(
        box, Size(width: 5, height: 5), .zero, Size(width: 4, height: 10), .zero),
      color: red)
    #expect(page.paint(root) == [whiteCanvas, expected])
  }

  @Test func overlappingRadiiAreScaledDownTogether() {
    var page = TestPage()
    let node = page.element(
      style {
        $0.backgroundColor = .absolute(AbsoluteColor(red))
        $0.borderTopLeftRadius = CornerRadius(.length(pixels: 30))
        $0.borderTopRightRadius = CornerRadius(.length(pixels: 50))
      })
    let root = block(page.root, 0, 0, 100, 50, children: [.box(block(node, 0, 0, 40, 20))])
    let box = Rectangle(left: 0, top: 0, width: 40, height: 20)

    // The top side: 40 / (30 + 50) = 0.5; the left: 20 / 30; the right:
    // 20 / 50 = 0.4, the smallest. Every radius is multiplied by 0.4.
    let expected = Command.fillRoundedRectangle(
      roundedRectangle: rounded(
        box, Size(width: 12, height: 12), Size(width: 20, height: 20), .zero, .zero),
      color: red)
    #expect(page.paint(root) == [whiteCanvas, expected])
  }

  @Test func borderOutlineIsRounded() {
    var page = TestPage()
    let node = page.element(
      style {
        $0.borderTopStyle = .solid
        $0.borderTopColor = .absolute(AbsoluteColor(blue))
        $0.borderTopLeftRadius = CornerRadius(.length(pixels: 4))
      })
    let edges = EdgeSizes(top: 2, right: 0, bottom: 0, left: 0)
    let root = block(
      page.root, 0, 0, 100, 50, children: [.box(block(node, 0, 0, 40, 20, border: edges))])

    let border = Border(
      outline: rounded(
        Rectangle(left: 0, top: 0, width: 40, height: 20), Size(width: 4, height: 4), .zero,
        .zero, .zero),
      top: BorderEdge(width: 2, color: blue, style: .solid),
      right: .none, bottom: .none, left: .none)
    #expect(page.paint(root) == [whiteCanvas, .drawBorder(border: border)])
  }

  @Test func overflowClipFollowsThePaddingEdgeCurve() {
    var page = TestPage()
    let clipping = page.element(
      style {
        $0.overflowX = .hidden
        $0.overflowY = .hidden
        $0.borderTopLeftRadius = CornerRadius(.length(pixels: 10))
      })
    let child = page.element(
      style { $0.backgroundColor = .absolute(AbsoluteColor(green)) }, in: clipping)
    let edges = EdgeSizes(top: 3, right: 0, bottom: 0, left: 4)
    let root = block(
      page.root, 0, 0, 100, 50,
      children: [
        .box(
          block(
            clipping, 0, 0, 40, 20, border: edges,
            children: [.box(block(child, 4, 3, 50, 30))]))
      ])

    // The inner radius is the outer one less the border: 10 - 4 by 10 - 3.
    let clip = rounded(
      Rectangle(left: 4, top: 3, width: 36, height: 17), Size(width: 6, height: 7), .zero,
      .zero, .zero)
    #expect(
      page.paint(root) == [
        whiteCanvas, .pushRoundedClip(roundedRectangle: clip), fill(4, 3, 50, 30, green),
        .popClip,
      ])
  }
}
