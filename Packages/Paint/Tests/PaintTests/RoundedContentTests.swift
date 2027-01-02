import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// What follows a box's rounded corners besides its border and overflow: its
/// shadows, its backgrounds, and a replaced element's image (CSS Backgrounds
/// 3, sections 4.3 and 6.1.1).
@Suite struct RoundedContentTests {
  private let edges = EdgeSizes(top: 2, right: 2, bottom: 2, left: 2)

  private func corners(_ configure: @escaping (inout ComputedStyle) -> Void = { _ in })
    -> ComputedStyle
  {
    style {
      $0.borderTopLeftRadius = CornerRadius(.length(pixels: 8))
      configure(&$0)
    }
  }

  private func box(
    _ left: Double, _ top: Double, _ width: Double, _ height: Double, radius: Double
  ) -> RoundedRectangle {
    RoundedRectangle(
      rectangle: Rectangle(left: left, top: top, width: width, height: height),
      topLeft: Size(width: radius, height: radius), topRight: .zero, bottomRight: .zero,
      bottomLeft: .zero)
  }

  /// A 40 by 20 box with a 2-wide border and a padding of 3.
  private func paint(_ page: TestPage, _ node: StyledNodeID) -> [Command] {
    var placed = block(node, 0, 0, 40, 20, border: edges)
    placed.padding = EdgeSizes(top: 3, right: 3, bottom: 3, left: 3)
    return page.paint(block(page.root, 0, 0, 100, 50, children: [.box(placed)]))
  }

  @Test func outerShadowsFollowTheBorderEdgeAndInnerOnesThePaddingEdge() {
    var page = TestPage()
    let node = page.element(
      corners {
        $0.boxShadow = [
          Shadow(offsetX: 1, offsetY: 1),
          Shadow(offsetX: 0, offsetY: 0, spread: 1, isInset: true),
        ]
      })
    let boxes = paint(page, node).compactMap { command -> RoundedRectangle? in
      guard case .drawBoxShadow(let shadow) = command else { return nil }
      return shadow.box
    }
    #expect(boxes == [box(0, 0, 40, 20, radius: 8), box(2, 2, 36, 16, radius: 6)])
  }

  @Test func aBackgroundColorFollowsTheEdgeItIsClippedTo() {
    for (clip, expected) in [
      (BackgroundClip.borderBox, box(0, 0, 40, 20, radius: 8)),
      (.paddingBox, box(2, 2, 36, 16, radius: 6)),
      (.contentBox, box(5, 5, 30, 10, radius: 3)),
    ] {
      var page = TestPage()
      let node = page.element(
        corners {
          $0.backgroundColor = .absolute(AbsoluteColor(red))
          $0.backgroundClip = [clip]
        })
      #expect(
        paint(page, node).last == .fillRoundedRectangle(roundedRectangle: expected, color: red))
    }
  }

  @Test func aBackgroundImageIsClippedToTheCurve() {
    var page = TestPage()
    let image = ImageReference(url: "a.png")
    let node = page.element(corners { $0.backgroundImage = [.url(image)] })
    page.tree.setImage(
      ReplacedContent(image: 1, naturalWidth: 40, naturalHeight: 20), for: image)
    let commands = paint(page, node)
    #expect(
      commands.dropFirst().first
        == .pushRoundedClip(roundedRectangle: box(0, 0, 40, 20, radius: 8)))
    #expect(commands.last == .popClip)
  }

  @Test func anImageElementIsClippedToTheContentEdge() {
    var page = TestPage()
    let node = page.element(corners())
    page.tree.setReplacedContent(
      ReplacedContent(image: 7, naturalWidth: 4, naturalHeight: 2), of: node)
    let commands = paint(page, node)
    #expect(
      commands.dropFirst().first
        == .pushRoundedClip(roundedRectangle: box(5, 5, 30, 10, radius: 3)))
    #expect(commands.count == 4)
  }
}
