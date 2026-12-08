import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// Images drawn in the content boxes of replaced elements.
@Suite struct ReplacedContentTests {
  private let loaded = ReplacedContent(image: 7, naturalWidth: 4, naturalHeight: 2)

  @Test func blockLevelImageFillsItsContentBoxAfterItsBorder() {
    var page = TestPage()
    let image = page.element(style { $0.borderTopStyle = .solid })
    page.tree.setReplacedContent(loaded, of: image)
    let edges = EdgeSizes(top: 1, right: 0, bottom: 0, left: 0)
    let root = block(
      page.root, 0, 0, 100, 50,
      children: [.box(block(image, 10, 5, 40, 21, border: edges))])

    let commands = page.paint(root)

    #expect(commands.count == 3)
    #expect(commands.last == draw(into: Rectangle(left: 10, top: 6, width: 40, height: 20)))
  }

  @Test func inlineImageIsDrawnInItsPlaceOnTheLine() {
    var page = TestPage()
    let paragraph = page.element()
    let image = page.element(in: paragraph)
    page.tree.setReplacedContent(loaded, of: image)
    let atomic = BoxFragment(
      kind: .atomicInline,
      node: image,
      borderBox: Rectangle(left: 20, top: 2, width: 8, height: 4)
    )
    let line = LineFragment(
      rectangle: Rectangle(left: 0, top: 0, width: 100, height: 10),
      baseline: 6,
      children: [.box(atomic)]
    )
    let root = block(
      page.root, 0, 0, 100, 50,
      children: [.box(block(paragraph, 0, 10, 100, 10, children: [.line(line)]))])

    #expect(
      page.paint(root) == [
        whiteCanvas, draw(into: Rectangle(left: 20, top: 12, width: 8, height: 4)),
      ])
  }

  @Test func sourceIsTheImagesPixelsNotItsNaturalSize() {
    var page = TestPage()
    let image = page.element()
    page.tree.setReplacedContent(
      ReplacedContent(image: 3, naturalWidth: 2, naturalHeight: 1, pixelWidth: 4, pixelHeight: 2),
      of: image)
    let root = block(page.root, 0, 0, 100, 50, children: [.box(block(image, 0, 0, 2, 1))])

    #expect(
      page.paint(root) == [
        whiteCanvas,
        draw(
          3, pixels: Size(width: 4, height: 2),
          into: Rectangle(left: 0, top: 0, width: 2, height: 1)),
      ])
  }

  @Test func imageNotLoadedDrawsNothing() {
    var page = TestPage()
    let image = page.element()
    page.tree.setReplacedContent(ReplacedContent(), of: image)
    let root = block(page.root, 0, 0, 100, 50, children: [.box(block(image, 0, 0, 20, 10))])

    #expect(page.paint(root) == [whiteCanvas])
  }

  @Test func hiddenImageDrawsNothing() {
    var page = TestPage()
    let image = page.element(style { $0.visibility = .hidden })
    page.tree.setReplacedContent(loaded, of: image)
    let root = block(page.root, 0, 0, 100, 50, children: [.box(block(image, 0, 0, 20, 10))])

    #expect(page.paint(root) == [whiteCanvas])
  }

  @Test func destinationSnapsToDevicePixels() {
    var page = TestPage()
    let image = page.element()
    page.tree.setReplacedContent(loaded, of: image)
    let root = block(
      page.root, 0, 0, 100, 50, children: [.box(block(image, 0.3, 0.6, 10.2, 5.1))])

    #expect(
      page.paint(root) == [
        whiteCanvas, draw(into: Rectangle(left: 0, top: 1, width: 11, height: 5)),
      ])
  }

  /// Image 7, all 4 by 2 pixels of it, drawn into `destination`.
  private func draw(into destination: Rectangle) -> Command {
    draw(7, pixels: Size(width: 4, height: 2), into: destination)
  }

  private func draw(_ image: UInt64, pixels: Size, into destination: Rectangle) -> Command {
    .drawImage(
      image: ImageIdentifier(rawValue: image),
      source: Rectangle(origin: Point(x: 0, y: 0), size: pixels),
      destination: destination
    )
  }
}
