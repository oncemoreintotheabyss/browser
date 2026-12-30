import DisplayList
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// What the reader is looking at stays where it is in the view as the page is laid out again.
///
/// https://drafts.csswg.org/css-scroll-anchoring-1/
@MainActor
@Suite struct SwiftPageScrollAnchoringTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )

  init() {
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
  }

  /// Loads a page and scrolls to 500 before its images are in.
  private func loadScrolling(_ name: String) async throws {
    page.load(try #require(URL(string: FixtureTransport.url(name).serialized)))
    try await wait { page.rendered != nil }
    #expect(page.rendered?.images.isEmpty == true)
    page.scrollPositionDidChange(to: 500)
    try await wait { !page.isLoading }
  }

  private func load(_ name: String) async throws {
    page.load(try #require(URL(string: FixtureTransport.url(name).serialized)))
    try await wait { !page.isLoading }
  }

  @Test func anImageArrivingAboveTheReaderScrollsThePageByItsHeight() async throws {
    try await loadScrolling("image-above-the-reader.html")

    #expect(page.scrollRequest?.position == 564)
  }

  @Test func aPageThatOptsOutIsNotScrolled() async throws {
    try await loadScrolling("scroll-anchoring-off.html")

    #expect(page.rendered?.images.count == 1)
    #expect(page.scrollPosition == 500)
  }

  @Test func resizingTheViewKeepsWhatTheReaderSees() async throws {
    try await load("scroll-anchor-resized.html")
    page.scrollPositionDidChange(to: 1000)

    // The box above the reader goes from 800 tall to 500.
    page.viewportDidChange(to: Size(width: 500, height: 600), scale: 1)
    try await wait { page.rendered?.contentSize.width == 500 }

    #expect(page.scrollRequest?.position == 700)
  }

  @Test func zoomingKeepsWhatTheReaderSees() async throws {
    try await load("scroll-anchor-resized.html")
    page.scrollPositionDidChange(to: 1000)

    // The page is laid out 400 wide, so what is seen starts at 400 and not 800.
    page.zoom = 2
    try await wait { page.rendered?.contentSize.width == 400 }

    #expect(page.scrollPosition == 600)
    #expect(page.scrollRequest?.position == 1200)
  }

  @Test func zoomingAPageThatStaysTheSameKeepsItsPlaceInTheZoomedView() async throws {
    try await load("tall.html")
    page.scrollPositionDidChange(to: 300)

    page.zoom = 2
    try await wait { page.rendered?.contentSize.width == 400 }

    #expect(page.scrollPosition == 300)
    #expect(page.scrollRequest?.position == 600)
  }
}
