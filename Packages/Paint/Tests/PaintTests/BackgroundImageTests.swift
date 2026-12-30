import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// Background images: CSS Backgrounds 3, section 2. Image 1 is 4 by 2
/// pixels; its natural size is 10 by 5.
@Suite struct BackgroundImageTests {
  private let tile = ImageReference(url: "tile.png")

  private func page(_ configure: (inout ComputedStyle) -> Void) -> (TestPage, BoxFragment) {
    var page = TestPage()
    page.tree.setImage(
      ReplacedContent(
        image: 1, naturalWidth: 10, naturalHeight: 5, pixelWidth: 4, pixelHeight: 2),
      for: tile)
    let node = page.element(
      style {
        $0.backgroundImage = [.url(tile)]
        configure(&$0)
      })
    let root = block(page.root, 0, 0, 100, 50, children: [.box(block(node, 0, 0, 30, 10))])
    return (page, root)
  }

  private func draw(_ left: Double, _ top: Double, _ width: Double = 10, _ height: Double = 5)
    -> Command
  {
    .drawImage(
      image: ImageIdentifier(rawValue: 1),
      source: Rectangle(left: 0, top: 0, width: 4, height: 2),
      destination: Rectangle(left: left, top: top, width: width, height: height))
  }

  private func clip(_ width: Double = 30, _ height: Double = 10) -> Command {
    .pushClip(rectangle: Rectangle(left: 0, top: 0, width: width, height: height))
  }

  @Test func repeatsToFillTheClipBoxFromTheTopLeft() {
    let (page, root) = page { _ in }

    #expect(
      page.paint(root) == [
        whiteCanvas, clip(),
        draw(0, 0), draw(10, 0), draw(20, 0), draw(0, 5), draw(10, 5), draw(20, 5),
        .popClip,
      ])
  }

  @Test func zoomScalesTheNaturalSizeAndThePosition() {
    let (page, root) = page {
      $0.backgroundRepeat = [BackgroundRepeat(horizontal: .noRepeat, vertical: .noRepeat)]
      $0.backgroundPositionX = [.length(pixels: 3)]
      $0.zoom = 1.5
    }

    #expect(page.paint(root) == [whiteCanvas, clip(), draw(4.5, 0, 15, 7.5), .popClip])
  }

  @Test func noRepeatCenteredIsOneCopyInTheMiddle() {
    let (page, root) = page {
      $0.backgroundRepeat = [BackgroundRepeat(horizontal: .noRepeat, vertical: .noRepeat)]
      $0.backgroundPositionX = [.percentage(percent: 50)]
      $0.backgroundPositionY = [.percentage(percent: 50)]
    }

    #expect(page.paint(root) == [whiteCanvas, clip(), draw(10, 2.5), .popClip])
  }

  @Test func containKeepsTheRatioInsideTheArea() {
    let (page, root) = page {
      $0.backgroundSize = [.contain]
      $0.backgroundRepeat = [BackgroundRepeat(horizontal: .noRepeat, vertical: .noRepeat)]
    }

    #expect(page.paint(root) == [whiteCanvas, clip(), draw(0, 0, 20, 10), .popClip])
  }

  @Test func roundFitsAWholeNumberOfCopies() {
    let (page, root) = page {
      $0.backgroundSize = [.explicit(width: .lengthPercentage(.length(pixels: 13)), height: .auto)]
      $0.backgroundRepeat = [BackgroundRepeat(horizontal: .round, vertical: .noRepeat)]
    }

    // 30 / 13 rounds to 2 copies of 15, and the height follows: 7.5.
    #expect(
      page.paint(root) == [
        whiteCanvas, clip(), draw(0, 0, 15, 7.5), draw(15, 0, 15, 7.5), .popClip,
      ])
  }

  @Test func spaceSpreadsWholeCopiesToTheEdges() {
    let (page, root) = page {
      $0.backgroundSize = [.explicit(width: .lengthPercentage(.length(pixels: 8)), height: .auto)]
      $0.backgroundRepeat = [BackgroundRepeat(horizontal: .space, vertical: .noRepeat)]
    }

    // Three copies of 8 in 30 leave 6, two gaps of 3.
    #expect(
      page.paint(root) == [
        whiteCanvas, clip(), draw(0, 0, 8, 4), draw(11, 0, 8, 4), draw(22, 0, 8, 4), .popClip,
      ])
  }

  @Test func imageNotLoadedDrawsNothingButTheColorStillPaints() {
    var page = TestPage()
    let node = page.element(
      style {
        $0.backgroundImage = [.url(ImageReference(url: "missing.png"))]
        $0.backgroundColor = .absolute(AbsoluteColor(red))
      })
    let root = block(page.root, 0, 0, 100, 50, children: [.box(block(node, 0, 0, 30, 10))])

    #expect(page.paint(root) == [whiteCanvas, fill(0, 0, 30, 10, red)])
  }

  @Test func colorIsClippedToTheBottomLayersClipBox() {
    var page = TestPage()
    let node = page.element(
      style {
        $0.backgroundColor = .absolute(AbsoluteColor(red))
        $0.backgroundClip = [.contentBox]
        $0.paddingTop = .length(pixels: 2)
      })
    let fragment = BoxFragment(
      kind: .block, node: node, borderBox: Rectangle(left: 0, top: 0, width: 30, height: 10),
      padding: EdgeSizes(top: 2, right: 0, bottom: 0, left: 0))
    let root = block(page.root, 0, 0, 100, 50, children: [.box(fragment)])

    #expect(page.paint(root) == [whiteCanvas, fill(0, 2, 30, 8, red)])
  }

  @Test func aLayerClippedToTextOrTheBorderAreaPaintsNothingYet() {
    var page = TestPage()
    let node = page.element(
      style {
        $0.backgroundColor = .absolute(AbsoluteColor(red))
        $0.backgroundClip = [.text]
      })
    let other = page.element(
      style {
        $0.backgroundColor = .absolute(AbsoluteColor(red))
        $0.backgroundClip = [.borderArea]
      })
    let root = block(
      page.root, 0, 0, 100, 50,
      children: [.box(block(node, 0, 0, 30, 10)), .box(block(other, 0, 10, 30, 10))])

    #expect(page.paint(root) == [whiteCanvas])
  }
}

/// A root element's background image belongs to the canvas.
@Suite struct CanvasBackgroundImageTests {
  @Test func rootImageRepeatsOverTheWholeCanvasFromTheRootsBox() {
    let tile = ImageReference(url: "tile.png")
    var page = TestPage(rootStyle: style { $0.backgroundImage = [.url(tile)] })
    page.tree.setImage(ReplacedContent(image: 1, naturalWidth: 50, naturalHeight: 50), for: tile)
    let root = block(page.root, 0, 0, 100, 20)

    let commands = page.paint(root)

    // A fill, the clip, two 50-pixel copies across the 100 by 50 canvas
    // (though the root is 20 tall), and the pop.
    #expect(commands.count == 1 + 1 + 2 + 1)
    #expect(commands[1] == .pushClip(rectangle: Rectangle(left: 0, top: 0, width: 100, height: 50)))
    #expect(commands.last == .popClip)
  }
}
