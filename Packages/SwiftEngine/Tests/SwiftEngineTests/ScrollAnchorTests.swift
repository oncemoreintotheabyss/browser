import DisplayList
import Testing
import Typesetting

@testable import SwiftEngine

/// When content above the reader grows (an image landing), the page scrolls by as much, so
/// what the reader was looking at stays put: a simplified CSS Scroll Anchoring.
///
/// https://drafts.csswg.org/css-scroll-anchoring/
@Suite struct ScrollAnchorTests {
  private let viewport = Size(width: 800, height: 600)

  /// `image-above-the-reader.html` rendered before its 64-pixel image lands and after.
  private func renderings() async throws -> (before: RenderedPage, after: RenderedPage) {
    let preparation = PagePreparation(
      textMeasurer: FixedWidthTextMeasurer(),
      subresources: TransportSubresourceFetcher(transport: FixtureTransport())
    )
    let whole = await preparation.prepareFully(
      try await FixtureTransport.document("image-above-the-reader.html"))
    let render = { (images: PageImages) in
      RenderedPage(
        document: whole.loaded, authorStylesheets: whole.stylesheets, images: images,
        viewport: viewport, scale: 1, textMeasurer: FixedWidthTextMeasurer())
    }
    return (render(PageImages()), render(whole.images))
  }

  @Test func whatTheReaderSeesStaysPutWhenContentAboveItGrows() async throws {
    let (before, after) = try await renderings()

    let anchor = try #require(before.scrollAnchor(at: 500, viewportWidth: viewport.width))

    #expect(after.scrollPosition(keeping: anchor) == 564)
  }

  @Test func aPageAtTheTopHasNoAnchor() async throws {
    let (before, _) = try await renderings()

    #expect(before.scrollAnchor(at: 0, viewportWidth: viewport.width) == nil)
  }
}
