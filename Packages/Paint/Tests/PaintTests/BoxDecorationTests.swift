import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// Backgrounds and borders of one box.
@Suite struct BoxDecorationTests {
  @Test func backgroundFillsTheBorderBoxAtItsAbsolutePosition() {
    var page = TestPage()
    let outer = page.element()
    let inner = page.element(
      style { $0.backgroundColor = .absolute(AbsoluteColor(red)) }, in: outer)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [.box(block(outer, 5, 5, 90, 30, children: [.box(block(inner, 10, 3, 20, 10))]))]
    )
    #expect(page.paint(root) == [whiteCanvas, fill(15, 8, 20, 10, red)])
  }

  @Test func borderTakesWidthsFromTheFragmentAndColorsAndStylesFromTheStyle() {
    var page = TestPage()
    let boxStyle = style {
      $0.color = AbsoluteColor(blue)
      $0.borderTopStyle = .solid
      $0.borderTopColor = .absolute(AbsoluteColor(red))
      $0.borderRightStyle = .dashed
      $0.borderRightColor = .currentColor
      $0.borderBottomStyle = .none
      $0.borderLeftStyle = .double
      $0.borderLeftColor = .absolute(AbsoluteColor(green))
    }
    let node = page.element(boxStyle)
    let edges = EdgeSizes(top: 1, right: 2, bottom: 3, left: 4)
    let root = block(
      page.root, 0, 0, 100, 40, children: [.box(block(node, 10, 10, 50, 20, border: edges))])
    let border = Border(
      outline: RoundedRectangle(rectangle: Rectangle(left: 10, top: 10, width: 50, height: 20)),
      top: BorderEdge(width: 1, color: red, style: .solid),
      right: BorderEdge(width: 2, color: blue, style: .dashed),
      bottom: .none,
      left: BorderEdge(width: 4, color: green, style: .double)
    )
    #expect(page.paint(root) == [whiteCanvas, .drawBorder(border: border)])
  }

  @Test func boxWithoutBackgroundOrBorderPaintsNothing() {
    var page = TestPage()
    let node = page.element(style { $0.borderTopStyle = .solid })
    let root = block(page.root, 0, 0, 100, 40, children: [.box(block(node, 0, 0, 100, 20))])
    #expect(page.paint(root) == [whiteCanvas])
  }

  @Test func hiddenBoxPaintsNothingButItsVisibleChildrenDo() {
    var page = TestPage()
    let hidden = page.element(
      style {
        $0.visibility = .hidden
        $0.backgroundColor = .absolute(AbsoluteColor(red))
      }
    )
    let child = page.element(
      style { $0.backgroundColor = .absolute(AbsoluteColor(green)) }, in: hidden)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [.box(block(hidden, 0, 0, 100, 20, children: [.box(block(child, 0, 0, 10, 10))]))]
    )
    #expect(page.paint(root) == [whiteCanvas, fill(0, 0, 10, 10, green)])
  }

  @Test func edgesSnapToDevicePixels() {
    var page = TestPage()
    let node = page.element(
      style {
        $0.backgroundColor = .absolute(AbsoluteColor(red))
        $0.borderTopStyle = .solid
      }
    )
    let edges = EdgeSizes(top: 1.3, right: 0, bottom: 0, left: 0)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [.box(block(node, 10.2, 10.4, 20.2, 9.9, border: edges))]
    )
    let border = Border(
      outline: RoundedRectangle(rectangle: Rectangle(left: 10, top: 10.5, width: 20.5, height: 10)),
      top: BorderEdge(width: 1, color: .black, style: .solid),
      right: .none,
      bottom: .none,
      left: .none
    )
    #expect(
      page.paint(root, scale: 2) == [
        whiteCanvas, fill(10, 10.5, 20.5, 10, red), .drawBorder(border: border),
      ]
    )
  }
}
