import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// The order of CSS 2 appendix E, clips, and opacity groups.
@Suite struct PaintOrderTests {
  private func colored(_ color: Color, _ configure: (inout ComputedStyle) -> Void = { _ in })
    -> ComputedStyle
  {
    style {
      $0.backgroundColor = .absolute(AbsoluteColor(color))
      configure(&$0)
    }
  }

  @Test func blocksPaintInTreeOrderParentFirst() {
    var page = TestPage()
    let first = page.element(colored(red))
    let child = page.element(colored(green), in: first)
    let second = page.element(colored(blue))
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(block(first, 0, 0, 100, 20, children: [.box(block(child, 0, 0, 10, 10))])),
        .box(block(second, 0, 20, 100, 20)),
      ]
    )
    #expect(
      page.paint(root) == [
        whiteCanvas, fill(0, 0, 100, 20, red), fill(0, 0, 10, 10, green),
        fill(0, 20, 100, 20, blue),
      ]
    )
  }

  @Test func positionedBoxesPaintAfterTheNormalFlowAndByZIndex() {
    var page = TestPage()
    let positive = page.element(
      colored(red) {
        $0.position = .relative
        $0.zIndex = .integer(2)
      })
    let negative = page.element(
      colored(green) {
        $0.position = .relative
        $0.zIndex = .integer(-1)
      })
    let auto = page.element(colored(blue) { $0.position = .relative })
    let plain = page.element(colored(.black))
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(block(positive, 0, 0, 10, 10)),
        .box(block(negative, 0, 10, 10, 10)),
        .box(block(auto, 0, 20, 10, 10)),
        .box(block(plain, 0, 30, 10, 10)),
      ]
    )
    #expect(
      page.paint(root) == [
        whiteCanvas,
        fill(0, 10, 10, 10, green),
        fill(0, 30, 10, 10, .black),
        fill(0, 20, 10, 10, blue),
        fill(0, 0, 10, 10, red),
      ]
    )
  }

  @Test func stackingContextKeepsItsDescendantsTogether() {
    var page = TestPage()
    let context = page.element(
      colored(red) {
        $0.position = .relative
        $0.zIndex = .integer(1)
      })
    let inside = page.element(
      colored(green) {
        $0.position = .relative
        $0.zIndex = .integer(5)
      }, in: context)
    let sibling = page.element(
      colored(blue) {
        $0.position = .relative
        $0.zIndex = .integer(2)
      })
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(block(context, 0, 0, 20, 20, children: [.box(block(inside, 0, 0, 10, 10))])),
        .box(block(sibling, 0, 20, 20, 20)),
      ]
    )
    #expect(
      page.paint(root) == [
        whiteCanvas, fill(0, 0, 20, 20, red), fill(0, 0, 10, 10, green), fill(0, 20, 20, 20, blue),
      ]
    )
  }

  @Test func autoPositionedBoxLeavesItsPositionedDescendantsToTheParentContext() {
    var page = TestPage()
    let auto = page.element(colored(red) { $0.position = .relative })
    let raised = page.element(
      colored(green) {
        $0.position = .relative
        $0.zIndex = .integer(1)
      }, in: auto)
    let flow = page.element(colored(blue) { $0.position = .relative }, in: auto)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(
          block(
            auto, 0, 0, 20, 20,
            children: [.box(block(raised, 0, 0, 10, 10)), .box(block(flow, 0, 10, 10, 10))]
          )
        )
      ]
    )
    #expect(
      page.paint(root) == [
        whiteCanvas, fill(0, 0, 20, 20, red), fill(0, 10, 10, 10, blue), fill(0, 0, 10, 10, green),
      ]
    )
  }

  @Test func floatsPaintWholeAfterBlockBackgroundsAndBeforeText() {
    var page = TestPage()
    let floated = page.element(colored(red) { $0.float = .left })
    let inside = page.element(colored(green), in: floated)
    let paragraph = page.element(colored(blue))
    let words = page.text("A", in: paragraph)
    let text = TextFragment(
      node: words,
      rectangle: Rectangle(left: 0, top: 0, width: 16, height: 16),
      baseline: 13,
      text: "A"
    )
    let line = LineFragment(
      rectangle: Rectangle(left: 0, top: 0, width: 100, height: 16),
      baseline: 13,
      children: [.text(text)]
    )
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(block(floated, 0, 0, 20, 20, children: [.box(block(inside, 0, 0, 10, 10))])),
        .box(block(paragraph, 0, 20, 100, 16, children: [.line(line)])),
      ]
    )
    let glyphRun = GlyphRun(
      font: Font(source: .installed(postScriptName: "FixedWidth"), size: 16),
      origin: Point(x: 0, y: 33),
      glyphs: [Glyph(identifier: 65, position: Point(x: 0, y: 0))],
      color: .black
    )
    #expect(
      page.paint(root) == [
        whiteCanvas,
        fill(0, 20, 100, 16, blue),
        fill(0, 0, 20, 20, red),
        fill(0, 0, 10, 10, green),
        .drawGlyphRun(glyphRun: glyphRun),
      ]
    )
  }

  @Test func opacityIsAGroupAroundTheBoxAndItsDescendants() {
    var page = TestPage()
    let faded = page.element(colored(red) { $0.opacity = 0.5 })
    let child = page.element(colored(green), in: faded)
    let after = page.element(colored(blue))
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(block(faded, 0, 0, 20, 20, children: [.box(block(child, 0, 0, 10, 10))])),
        .box(block(after, 0, 20, 20, 20)),
      ]
    )
    #expect(
      page.paint(root) == [
        whiteCanvas,
        fill(0, 20, 20, 20, blue),
        .pushOpacity(opacity: 0.5),
        fill(0, 0, 20, 20, red),
        fill(0, 0, 10, 10, green),
        .popOpacity,
      ]
    )
  }

  @Test func overflowClipsDescendantsToThePaddingBoxButNotTheBoxItself() {
    var page = TestPage()
    let clipping = page.element(
      colored(red) {
        $0.overflowX = .hidden
        $0.overflowY = .hidden
      })
    let child = page.element(colored(green), in: clipping)
    let edges = EdgeSizes(top: 2, right: 2, bottom: 2, left: 2)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(
          block(
            clipping, 10, 10, 20, 20, border: edges, children: [.box(block(child, 2, 2, 50, 50))]))
      ]
    )
    let clip = Rectangle(left: 12, top: 12, width: 16, height: 16)
    #expect(
      page.paint(root) == [
        whiteCanvas,
        fill(10, 10, 20, 20, red),
        .pushClip(rectangle: clip),
        fill(12, 12, 50, 50, green),
        .popClip,
      ]
    )
  }

  @Test func positionedDescendantOfAClippingBoxIsClippedWhenPaintedLater() {
    var page = TestPage()
    let clipping = page.element(style { $0.overflowX = .clip })
    let positioned = page.element(colored(green) { $0.position = .relative }, in: clipping)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(block(clipping, 10, 0, 20, 20, children: [.box(block(positioned, 0, 0, 50, 10))]))
      ]
    )
    let clip = Rectangle(left: 10, top: -1_000_000, width: 20, height: 2_000_020)
    #expect(
      page.paint(root) == [
        whiteCanvas,
        .pushClip(rectangle: clip),
        fill(10, 0, 50, 10, green),
        .popClip,
      ]
    )
  }
}
