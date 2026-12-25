import DisplayList
import EngineInterface
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// Zoom in a Swift page: laid out for the zoomed width, drawn larger.
@MainActor
@Suite struct SwiftPageZoomTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )

  @Test func zoomingLaysThePageOutForASmallerWidthDrawnAtAHigherScale() {
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 2)

    page.zoom = 2

    #expect(page.viewport == Viewport(size: Size(width: 400, height: 300), scale: 4, zoom: 2))
  }

  @Test func aZoomOutsideTheRangeIsLimited() {
    page.zoom = 0.01

    #expect(page.zoom == PageZoom.range.lowerBound)
  }

  @Test func scrollPositionsAreKeptInPageUnits() async throws {
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
    page.zoom = 2
    page.load(URL(string: FixtureTransport.url("tall.html").serialized)!)
    try await wait { !page.isLoading && page.rendered != nil }

    page.scroll(to: 100)
    page.scrollPositionDidChange(to: 300)

    #expect(page.scrollRequest?.position == 200)
    #expect(page.scrollPosition == 150)
  }

  /// A tab shown again gets a new content view, which starts where the
  /// last one was scrolled, in the view's zoomed units (issue 1506).
  @Test func aNewContentViewStartsWhereThePageWasScrolled() async throws {
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
    page.zoom = 2
    page.load(URL(string: FixtureTransport.url("tall.html").serialized)!)
    try await wait { !page.isLoading && page.rendered != nil }

    page.scrollPositionDidChange(to: 300)

    #expect(page.contentViewScrollOffset == 300)
  }
}
