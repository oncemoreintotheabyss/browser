import DisplayList
import Testing
import Typesetting
import WebURL

@testable import SwiftEngine

/// A fixture page styled, laid out with the fixed width measurer (every
/// character one em wide), and painted; then asked what is under a point.
@Suite struct RenderedPageTests {
  private let viewport = Size(width: 800, height: 600)

  private func rendered(_ name: String) async throws -> RenderedPage {
    RenderedPage(
      document: try await FixtureTransport.document(name),
      viewport: viewport,
      scale: 1,
      textMeasurer: FixedWidthTextMeasurer()
    )
  }

  @Test func theTitleIsTheTitleElementsTextWithWhiteSpaceCollapsed() async throws {
    let document = try await FixtureTransport.document("first.html")
    #expect(
      DocumentTitle(tree: document.tree.dom, document: document.document).text == "The first page")
  }

  @Test func aStyledPageRendersWithItsOwnStyleSheet() async throws {
    let page = try await rendered("welcome.html")
    guard case .fillRectangle(_, let canvas) = page.displayList.commands.first else {
      Issue.record("The list does not start with the canvas")
      return
    }
    // The body's #fdfaf3, propagated to the canvas.
    #expect(canvas.red == 0xfd / 255.0 && canvas.blue == 0xf3 / 255.0)
  }

  @Test func aDocumentWithoutATitleHasAnEmptyOne() async throws {
    let document = try await FixtureTransport.document("based.html")
    #expect(DocumentTitle(tree: document.tree.dom, document: document.document).text.isEmpty)
  }

  @Test func aRelativeLinkIsResolvedAgainstTheDocument() async throws {
    let page = try await rendered("first.html")
    #expect(page.link(at: Point(x: 5, y: 10)) == FixtureTransport.url("second.html"))
  }

  @Test func textInsideALinkFindsTheLink() async throws {
    let page = try await rendered("first.html")
    // "Third" in an `em`, and ", emphasized" after it, in the second row.
    let third = WebURL("https://example.test/folder/third.html")
    #expect(page.link(at: Point(x: 5, y: 30)) == third)
    #expect(page.link(at: Point(x: 100, y: 30)) == third)
  }

  @Test func otherSchemesAreStillLinks() async throws {
    let page = try await rendered("first.html")
    #expect(page.link(at: Point(x: 5, y: 50)) == WebURL("mailto:someone@example.test"))
  }

  @Test func anAnchorWithoutAnAddressAndPlainTextAreNotLinks() async throws {
    let page = try await rendered("first.html")
    #expect(page.link(at: Point(x: 5, y: 70)) == nil)
    #expect(page.link(at: Point(x: 5, y: 90)) == nil)
  }

  @Test func besideALinksTextIsNotTheLink() async throws {
    let page = try await rendered("first.html")
    #expect(page.link(at: Point(x: 700, y: 10)) == nil)
  }

  @Test func theFirstBaseElementWithAnAddressIsTheBase() async throws {
    let page = try await rendered("based.html")
    #expect(page.link(at: Point(x: 5, y: 10)) == WebURL("https://elsewhere.test/folder/page.html"))
  }

  @Test func fontRelativeUnitsUseTheTextMeasurersMetrics() async throws {
    let page = try await rendered("font-metrics.html")
    // 100ex at 16px: 0.8em an ex with the fixed width measurer, not the
    // fallback's 0.5em.
    #expect(page.contentSize.height == 1280)
  }

  @Test func theContentIsAtLeastTheViewport() async throws {
    let page = try await rendered("second.html")
    #expect(page.contentSize == viewport)
  }

  @Test func aTallPageIsAsTallAsItsContentWithTheRootsMargin() async throws {
    let page = try await rendered("tall.html")
    #expect(page.contentSize == Size(width: 800, height: 2030))
  }

  @Test func aQuirksModeDocumentIsLaidOutInQuirksMode() async throws {
    let page = try await rendered("quirks.html")
    // No doctype, so the link's `height: 100%` resolves against the
    // viewport through `body` and `html` (Quirks Mode, section 3.5).
    #expect(page.link(at: Point(x: 5, y: 590)) == FixtureTransport.url("second.html"))
  }

  @Test func theCanvasCoversTheWholeContent() async throws {
    let page = try await rendered("tall.html")
    guard case .fillRectangle(let rectangle, _) = page.displayList.commands.first else {
      Issue.record("The list does not start with the canvas")
      return
    }
    #expect(rectangle.size == page.contentSize)
  }
}
