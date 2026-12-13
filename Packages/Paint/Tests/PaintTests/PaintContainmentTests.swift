import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// `contain: paint`, from CSS Containment 2, section 3.5.
@Suite struct PaintContainmentTests {
  private func colored(_ color: Color, _ configure: (inout ComputedStyle) -> Void = { _ in })
    -> ComputedStyle
  {
    style {
      $0.backgroundColor = .absolute(AbsoluteColor(color))
      configure(&$0)
    }
  }

  @Test func paintContainmentClipsDescendantsToThePaddingBox() {
    var page = TestPage()
    let contained = page.element(colored(red) { $0.contain = Containment(paint: true) })
    let child = page.element(colored(green), in: contained)
    let edges = EdgeSizes(top: 2, right: 2, bottom: 2, left: 2)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(
          block(
            contained, 10, 10, 20, 20, border: edges, children: [.box(block(child, 2, 2, 50, 50))]))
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

  @Test func paintContainmentClipsBothAxesBesideOverflowClipOnOne() {
    var page = TestPage()
    let contained = page.element(
      style {
        $0.contain = .content
        $0.overflowX = .clip
      })
    let child = page.element(colored(green), in: contained)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(block(contained, 10, 0, 20, 20, children: [.box(block(child, 0, 0, 50, 50))]))
      ]
    )
    #expect(
      page.paint(root) == [
        whiteCanvas,
        .pushClip(rectangle: Rectangle(left: 10, top: 0, width: 20, height: 20)),
        fill(10, 0, 50, 50, green),
        .popClip,
      ]
    )
  }

  @Test func paintContainmentClipFollowsRoundedCorners() {
    var page = TestPage()
    let contained = page.element(
      style {
        $0.contain = .strict
        $0.borderTopLeftRadius = CornerRadius(.length(pixels: 10))
      })
    let child = page.element(colored(green), in: contained)
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(block(contained, 0, 0, 20, 20, children: [.box(block(child, 0, 0, 50, 50))]))
      ]
    )
    let commands = page.paint(root)
    #expect(commands.contains { if case .pushRoundedClip = $0 { true } else { false } })
  }

  /// The span neither clips its overflowing inline-block nor becomes a
  /// stacking context, which would paint it after the positioned box.
  @Test func paintContainmentDoesNothingOnAnInlineBox() {
    var page = TestPage()
    let positioned = page.element(colored(blue) { $0.position = .relative })
    let paragraph = page.element()
    let span = page.element(
      colored(red) {
        $0.contain = Containment(paint: true)
        $0.display = .inline
      }, in: paragraph)
    let inlineBlock = page.element(colored(green) { $0.display = .inlineBlock }, in: span)
    let atomic = BoxFragment(
      kind: .atomicInline,
      node: inlineBlock,
      borderBox: Rectangle(left: 0, top: 0, width: 50, height: 10)
    )
    let piece = BoxFragment(
      kind: .inline,
      node: span,
      borderBox: Rectangle(left: 0, top: 0, width: 20, height: 10),
      children: [.box(atomic)]
    )
    let line = LineFragment(
      rectangle: Rectangle(left: 0, top: 0, width: 100, height: 20),
      baseline: 16,
      children: [.box(piece)]
    )
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(block(positioned, 0, 0, 10, 10)),
        .box(block(paragraph, 0, 10, 100, 20, children: [.line(line)])),
      ]
    )
    #expect(
      page.paint(root) == [
        whiteCanvas,
        fill(0, 10, 20, 10, red),
        fill(0, 10, 50, 10, green),
        fill(0, 0, 10, 10, blue),
      ]
    )
  }

  /// The root's `overflow` goes to the viewport, so its used value is
  /// `visible`, which paint containment then turns into `clip`.
  @Test func paintContainmentOnTheRootClipsToItsPaddingBox() {
    var page = TestPage(
      rootStyle: colored(.white) {
        $0.contain = Containment(paint: true)
        $0.overflowX = .hidden
      })
    let child = page.element(colored(green))
    let edges = EdgeSizes(top: 2, right: 2, bottom: 2, left: 2)
    let root = block(
      page.root, 0, 0, 100, 40, border: edges, children: [.box(block(child, 2, 30, 50, 50))])
    #expect(
      page.paint(root) == [
        whiteCanvas,
        .pushClip(rectangle: Rectangle(left: 2, top: 2, width: 96, height: 36)),
        fill(2, 30, 50, 50, green),
        .popClip,
      ]
    )
  }

  /// The contained box paints after the positioned box before it, at level
  /// 0 in tree order, as a stacking context does.
  @Test func paintContainmentMakesAStackingContext() {
    var page = TestPage()
    let positioned = page.element(colored(blue) { $0.position = .relative })
    let contained = page.element(colored(red) { $0.contain = Containment(paint: true) })
    let root = block(
      page.root, 0, 0, 100, 40,
      children: [
        .box(block(positioned, 0, 0, 10, 10)),
        .box(block(contained, 0, 10, 10, 10)),
      ]
    )
    #expect(
      page.paint(root) == [
        whiteCanvas,
        fill(0, 0, 10, 10, blue),
        fill(0, 10, 10, 10, red),
      ]
    )
  }
}
