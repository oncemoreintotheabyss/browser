import DisplayList
import EngineInterface
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// A text file's place in the window: clear of the title bar and the sides.
@MainActor
@Suite struct TextFilePlaceTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )

  init() {
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
  }

  @Test func aTextFileStartsBelowTheTitleBarWithMarginsAtTheSides() async throws {
    page.topInset = 32

    try await load("plain.txt")

    #expect(textOrigin == Point(x: 16, y: 32))
    #expect(page.rendered?.contentSize.width == 800)
  }

  @Test func withNoTitleBarTheTopHasTheSidesMargin() async throws {
    try await load("plain.txt")

    #expect(textOrigin == Point(x: 16, y: 16))
  }

  @Test func aTextFileAlreadyShowingFollowsTheTitleBar() async throws {
    try await load("plain.txt")

    page.topInset = 40

    try await wait { textOrigin == Point(x: 16, y: 40) }
  }

  @Test func zoomingLeavesTheSameSpaceOnScreen() async throws {
    page.topInset = 40
    page.zoom = 2

    try await load("plain.txt")

    // In page units, which are shown twice as large.
    #expect(textOrigin == Point(x: 8, y: 20))
  }

  @Test func aWebPageKeepsItsOwnLayoutAndIsNotRenderedAgain() async throws {
    try await load("second.html")
    let (origin, shownCount) = (textOrigin, page.renderer.shownCount)

    page.topInset = 32

    #expect(!page.renderer.isRendering)
    try await load("second.html")
    #expect(textOrigin == origin)
    #expect(page.renderer.shownCount == shownCount + 1)
  }

  private func load(_ name: String) async throws {
    page.load(try #require(URL(string: FixtureTransport.url(name).serialized)))
    try await wait { !page.isLoading && page.rendered != nil }
  }

  /// The top left corner of the page's first line of text.
  private var textOrigin: Point? {
    page.rendered?.text.index.lines.first?.rectangle.origin
  }
}
