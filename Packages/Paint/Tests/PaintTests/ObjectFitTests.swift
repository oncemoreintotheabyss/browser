import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// `object-fit` and `object-position`, from CSS Images 4, section 5.1, and
/// CSS Images 3, section 4.6: a 20 by 10 image in a 40 by 40 content box at 10, 10.
@Suite struct ObjectFitTests {
  private func paint(
    _ content: ReplacedContent = ReplacedContent(image: 1, naturalWidth: 20, naturalHeight: 10),
    _ configure: @escaping (inout ComputedStyle) -> Void
  ) -> [Command] {
    var page = TestPage()
    let image = page.element(style(configure))
    page.tree.setReplacedContent(content, of: image)
    return page.paint(
      block(page.root, 0, 0, 100, 50, children: [.box(block(image, 10, 10, 40, 40))]))
  }

  private func image(_ left: Double, _ top: Double, _ width: Double, _ height: Double) -> Command {
    .drawImage(
      image: ImageIdentifier(rawValue: 1),
      source: Rectangle(left: 0, top: 0, width: 20, height: 10),
      destination: Rectangle(left: left, top: top, width: width, height: height))
  }

  private let clip = Command.pushClip(
    rectangle: Rectangle(left: 10, top: 10, width: 40, height: 40))

  @Test(arguments: [
    (ObjectFit.fill, [10.0, 10, 40, 40]), (.contain, [10, 20, 40, 20]), (.none, [20, 25, 20, 10]),
    (.scaleDown, [20, 25, 20, 10]), (.coverScaleDown, [20, 25, 20, 10]),
  ])
  func contentThatFitsIsNotClipped(fit: ObjectFit, place: [Double]) {
    #expect(
      paint { $0.objectFit = fit } == [whiteCanvas, image(place[0], place[1], place[2], place[3])])
  }

  @Test func coverFillsTheBoxAndIsClippedToIt() {
    #expect(
      paint { $0.objectFit = .cover } == [whiteCanvas, clip, image(-10, 10, 80, 40), .popClip])
  }

  /// A percentage is of the space left over, which is negative when the
  /// content is larger than the box.
  @Test func thePositionMovesTheContent() {
    let commands = paint {
      $0.objectFit = .cover
      $0.objectPosition.horizontal = .percentage(percent: 100)
    }
    #expect(commands == [whiteCanvas, clip, image(-30, 10, 80, 40), .popClip])

    let moved = paint {
      $0.objectFit = .contain
      $0.objectPosition.vertical = .length(pixels: 5)
    }
    #expect(moved == [whiteCanvas, image(10, 15, 40, 20)])
  }

  /// The size comes from the natural dimensions, not the image's own pixels.
  @Test func aDenseImageFitsByItsNaturalSize() {
    let dense = ReplacedContent(
      image: 1, naturalWidth: 10, naturalHeight: 5, pixelWidth: 20, pixelHeight: 10)
    #expect(paint(dense) { $0.objectFit = .none } == [whiteCanvas, image(25, 28, 10, 5)])
  }
}
