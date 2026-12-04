import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// The canvas background, CSS Backgrounds 3 section 2.11.
@Suite struct CanvasTests {
  @Test func emptyDocumentPaintsTheDefaultCanvasColor() {
    let page = TestPage()
    #expect(page.paint(nil) == [whiteCanvas])
  }

  @Test func transparentRootPaintsTheDefaultCanvasColor() {
    let page = TestPage(rootStyle: ComputedStyle())
    #expect(page.paint(block(page.root, 0, 0, 100, 20)) == [whiteCanvas])
  }

  @Test func rootBackgroundIsTheCanvasBackgroundAndNotPaintedOnTheRootBox() {
    let page = TestPage(rootStyle: style { $0.backgroundColor = .absolute(AbsoluteColor(green)) })
    #expect(page.paint(block(page.root, 0, 0, 100, 20)) == [fill(0, 0, 100, 50, green)])
  }

  @Test func canvasCoversADocumentTallerThanTheViewport() {
    let page = TestPage(rootStyle: style { $0.backgroundColor = .absolute(AbsoluteColor(green)) })
    #expect(page.paint(block(page.root, 0, 0, 100, 80)) == [fill(0, 0, 100, 80, green)])
  }

  @Test func bodyBackgroundPropagatesWhenTheRootIsTransparent() {
    var page = TestPage(rootStyle: ComputedStyle())
    _ = page.element(style { $0.display = .none })
    let body = page.element(style { $0.backgroundColor = .absolute(AbsoluteColor(blue)) })
    let root = block(page.root, 0, 0, 100, 30, children: [.box(block(body, 8, 8, 84, 14))])
    #expect(page.paint(root) == [fill(0, 0, 100, 50, blue)])
  }

  @Test func bodyBackgroundStaysOnTheBodyWhenTheRootHasOne() {
    var page = TestPage(rootStyle: style { $0.backgroundColor = .absolute(AbsoluteColor(green)) })
    let body = page.element(style { $0.backgroundColor = .absolute(AbsoluteColor(blue)) })
    let root = block(page.root, 0, 0, 100, 30, children: [.box(block(body, 8, 8, 84, 14))])
    #expect(page.paint(root) == [fill(0, 0, 100, 50, green), fill(8, 8, 84, 14, blue)])
  }
}
