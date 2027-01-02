import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// `overflow-clip-margin`, from CSS Overflow 3 and 4, section 3.2.
@Suite struct OverflowClipMarginTests {
  /// What clips the content of a 40 by 40 box at 10, 10 with a 2-wide border
  /// and a padding of 3.
  private func clips(_ configure: @escaping (inout ComputedStyle) -> Void) -> [Command] {
    var page = TestPage()
    let clipped = page.element(style(configure))
    let child = page.element(style { $0.backgroundColor = .absolute(AbsoluteColor(green)) })
    var placed = block(
      clipped, 10, 10, 40, 40, border: EdgeSizes(top: 2, right: 2, bottom: 2, left: 2),
      children: [.box(block(child, 5, 5, 90, 90))])
    placed.padding = EdgeSizes(top: 3, right: 3, bottom: 3, left: 3)
    return page.paint(block(page.root, 0, 0, 100, 100, children: [.box(placed)])).filter {
      switch $0 {
      case .pushClip, .pushRoundedClip: true
      default: false
      }
    }
  }

  private func margins(_ box: BackgroundBox, _ offset: Double, in style: inout ComputedStyle) {
    let margin = OverflowClipMargin(box: box, offset: offset)
    style.overflowClipMarginTop = margin
    style.overflowClipMarginRight = margin
    style.overflowClipMarginBottom = margin
    style.overflowClipMarginLeft = margin
  }

  private func square(_ left: Double, _ top: Double, _ width: Double, _ height: Double) -> Command {
    .pushClip(rectangle: Rectangle(left: left, top: top, width: width, height: height))
  }

  @Test(arguments: [
    (BackgroundBox.paddingBox, 0.0, 12.0, 36.0), (.paddingBox, 5, 7, 46), (.borderBox, 0, 10, 40),
    (.borderBox, 5, 5, 50), (.contentBox, 0, 15, 30), (.contentBox, -5, 20, 20),
  ])
  func clipIsMeasuredFromItsBox(box: BackgroundBox, offset: Double, start: Double, size: Double) {
    let clips = clips {
      $0.overflowX = .clip
      $0.overflowY = .clip
      margins(box, offset, in: &$0)
    }
    #expect(clips == [square(start, start, size, size)])
  }

  @Test func eachSideHasItsOwn() {
    let clips = clips {
      $0.overflowX = .clip
      $0.overflowY = .clip
      $0.overflowClipMarginTop.offset = 1
      $0.overflowClipMarginRight.offset = 2
      $0.overflowClipMarginBottom.offset = 3
      $0.overflowClipMarginLeft.offset = 4
    }
    #expect(clips == [square(8, 11, 42, 40)])
  }

  /// "the overflow clip edge is clamped to stay within the element's padding
  /// box", and `border-box` acts as `padding-box` whatever its offset.
  @Test(arguments: [
    (BackgroundBox.paddingBox, 5.0, 12.0, 36.0), (.paddingBox, -5, 17, 26),
    (.contentBox, 2, 13, 34), (.contentBox, 9, 12, 36), (.borderBox, -5, 12, 36),
  ])
  func aScrollContainerOnlyShrinksItsClip(
    box: BackgroundBox, offset: Double, start: Double, size: Double
  ) {
    let clips = clips {
      $0.overflowX = .hidden
      $0.overflowY = .hidden
      margins(box, offset, in: &$0)
    }
    #expect(clips == [square(start, start, size, size)])
  }

  @Test func paintContainmentClipsThereToo() {
    let clips = clips {
      $0.contain = Containment(paint: true)
      margins(.borderBox, 5, in: &$0)
    }
    #expect(clips == [square(5, 5, 50, 50)])
  }

  /// The corners are shaped as a shadow's with the same spread: a radius of
  /// 10 grows by all of 5.
  @Test func cornersGrowAsAShadowsDo() {
    let clips = clips {
      $0.overflowX = .clip
      $0.overflowY = .clip
      $0.borderTopLeftRadius = CornerRadius(.length(pixels: 10))
      margins(.borderBox, 5, in: &$0)
    }
    #expect(
      clips == [
        .pushRoundedClip(
          roundedRectangle: RoundedRectangle(
            rectangle: Rectangle(left: 5, top: 5, width: 50, height: 50),
            topLeft: Size(width: 15, height: 15), topRight: .zero, bottomRight: .zero,
            bottomLeft: .zero))
      ])
  }
}
