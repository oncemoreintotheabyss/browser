import DisplayList
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// When a band comes into view, the next one is drawn before it scrolls in.
@MainActor
@Suite struct BandDrawingAheadTests {
  @Test func theBandBelowIsDrawnWhenTheFirstComesIntoView() async throws {
    let page = RenderedPage(
      document: try await FixtureTransport.document("tall.html"),
      viewport: Size(width: 800, height: 600),
      scale: 1,
      textMeasurer: FixedWidthTextMeasurer()
    )
    let bands = PageBands(displayList: page.displayList, contentSize: page.contentSize)
    let cache = BandImageCache()
    cache.show(rendering: 1)

    await cache.drawAhead(of: BandKey(rendering: 1, band: 0, scale: 2), in: bands)

    #expect(cache.images[BandKey(rendering: 1, band: 1, scale: 2)] != nil)
    #expect(cache.images[BandKey(rendering: 1, band: 0, scale: 2)] == nil)
  }
}
