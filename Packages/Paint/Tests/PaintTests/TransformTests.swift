import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// Boxes painted through their `transform` and `scale` (CSS Transforms 1 and 2).
@Suite struct TransformTests {
  private func colored(_ color: Color, _ configure: (inout ComputedStyle) -> Void = { _ in })
    -> ComputedStyle
  {
    style {
      $0.backgroundColor = .absolute(AbsoluteColor(color))
      configure(&$0)
    }
  }

  /// A page with one 20 by 10 box at (30, 20), and a green 5 by 5 box in it.
  private func painted(_ configure: (inout ComputedStyle) -> Void) -> [Command] {
    var page = TestPage()
    let moved = page.element(colored(red, configure))
    let child = page.element(colored(green), in: moved)
    let inside = Fragment.box(block(child, 0, 0, 5, 5))
    return page.paint(
      block(
        page.root, 0, 0, 100, 40, children: [.box(block(moved, 30, 20, 20, 10, children: [inside]))]
      )
    )
  }

  private func transform(_ entries: Double...) -> Command {
    .pushTransform(
      transform: AffineTransform(
        scaleX: entries[0], shearY: entries[1], shearX: entries[2], scaleY: entries[3],
        translationX: entries[4], translationY: entries[5]))
  }

  private let box = [fill(30, 20, 20, 10, red), fill(30, 20, 5, 5, green)]

  @Test func aTransformMovesTheBoxAndWhatIsInIt() {
    let commands = painted {
      $0.transform = [
        .translate(horizontal: .percentage(percent: 50), vertical: .length(pixels: 3))
      ]
    }

    #expect(commands == [whiteCanvas, transform(1, 0, 0, 1, 10, 3)] + box + [.popTransform])
  }

  @Test func aScaleIsAboutTheCenterOfTheBox() {
    let commands = painted { $0.scale = .factors(scaleX: 2, scaleY: 3, scaleZ: 1) }

    #expect(commands == [whiteCanvas, transform(2, 0, 0, 3, -40, -50)] + box + [.popTransform])
  }

  /// Percentages are of the box, and lengths from its top left corner.
  @Test func transformOriginMovesThePointItTurnsAbout() {
    let commands = painted {
      $0.scale = .factors(scaleX: 2, scaleY: 2, scaleZ: 1)
      $0.transform = [.scale(horizontal: 2, vertical: 1)]
      $0.transformOrigin = TransformOrigin(
        horizontal: .percentage(percent: 100), vertical: .length(pixels: 0), depth: 5)
    }

    #expect(commands == [whiteCanvas, transform(4, 0, 0, 2, -150, -20)] + box + [.popTransform])
  }

  @Test func scaleAppliesOutsideTheTransform() {
    let commands = painted {
      $0.scale = .factors(scaleX: 2, scaleY: 2, scaleZ: 1)
      $0.transform = [.translate(horizontal: .length(pixels: 5), vertical: .zero)]
    }

    #expect(commands == [whiteCanvas, transform(2, 0, 0, 2, -30, -25)] + box + [.popTransform])
  }

  @Test func aBoxScaledToNothingIsNotDrawn() {
    #expect(painted { $0.transform = [.scale(horizontal: 0, vertical: 1)] } == [whiteCanvas])
  }

  @Test func opacityAndTransformShareOneStackingContext() {
    let commands = painted {
      $0.opacity = 0.5
      $0.transform = [.translate(horizontal: .length(pixels: 5), vertical: .zero)]
    }

    #expect(
      commands
        == [whiteCanvas, transform(1, 0, 0, 1, 5, 0), .pushOpacity(opacity: 0.5)] + box
        + [.popOpacity, .popTransform])
  }

  @Test func aTransformedBoxPaintsAfterTheNormalFlow() {
    var page = TestPage()
    let moved = page.element(
      colored(red) { $0.transform = [.scale(horizontal: 1, vertical: 1)] })
    let next = page.element(colored(green))
    let commands = page.paint(
      block(
        page.root, 0, 0, 100, 40,
        children: [.box(block(moved, 0, 0, 10, 10)), .box(block(next, 0, 10, 10, 10))]))

    #expect(
      commands == [
        whiteCanvas, fill(0, 10, 10, 10, green), transform(1, 0, 0, 1, 0, 0),
        fill(0, 0, 10, 10, red), .popTransform,
      ])
  }

  @Test func theClipOfABoxAroundIsOutsideTheTransform() {
    var page = TestPage()
    let clipping = page.element(
      style {
        $0.overflowX = .hidden
        $0.overflowY = .hidden
      })
    let moved = page.element(
      colored(red) { $0.transform = [.scale(horizontal: 1, vertical: 1)] }, in: clipping)
    let commands = page.paint(
      block(
        page.root, 0, 0, 100, 40,
        children: [
          .box(block(clipping, 0, 0, 10, 10, children: [.box(block(moved, 0, 0, 20, 20))]))
        ]))

    #expect(
      commands == [
        whiteCanvas, .pushClip(rectangle: Rectangle(left: 0, top: 0, width: 10, height: 10)),
        transform(1, 0, 0, 1, 0, 0), fill(0, 0, 20, 20, red), .popTransform, .popClip,
      ])
  }

  @Test func anInlineBoxIsNotTransformed() {
    var page = TestPage()
    let span = page.element(
      colored(red) { $0.transform = [.scale(horizontal: 2, vertical: 2)] })
    let rectangle = Rectangle(left: 0, top: 0, width: 10, height: 10)
    let piece = BoxFragment(kind: .inline, node: span, borderBox: rectangle)
    let line = LineFragment(rectangle: rectangle, baseline: 8, children: [.box(piece)])

    #expect(
      page.paint(block(page.root, 0, 0, 100, 40, children: [.line(line)]))
        == [whiteCanvas, fill(0, 0, 10, 10, red)])
  }
}
