import DisplayList
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// A page whose root element has a `scroll-snap-type` comes to rest at its snap positions.
@MainActor
@Suite struct SwiftPageSnappingTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )

  init() {
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
  }

  private func load(_ name: String) async throws {
    page.load(try #require(URL(string: FixtureTransport.url(name).serialized)))
    try await wait { !page.isLoading }
  }

  private var requested: Double? { page.scrollRequest?.position }

  @Test func thePagesPositionsAreItsSnapAreasAligned() async throws {
    try await load("snap-sections.html")
    let snapping = try #require(page.rendered?.snapping)

    // The snapport is from 50 to 540. The page is 3200 tall, so it scrolls no further than 2600.
    #expect(snapping.isMandatory)
    #expect(snapping.snapportHeight == 490)
    #expect(snapping.positions.map(\.position) == [0, 0, 405, 880, 2550])
    #expect(snapping.positions.map(\.alwaysStops) == [false, false, false, false, true])
  }

  @Test func aPageWithoutAScrollSnapTypeDoesNotSnap() async throws {
    try await load("tall.html")

    #expect(page.rendered?.snapping == nil)
  }

  @Test func ofTwoElementsAlignedInOnePlaceThePageIsSnappedToTheInnerOne() async throws {
    try await load("snap-sections.html")
    let rendered = try #require(page.rendered)

    let element = try #require(rendered.snappedElement(at: 0))

    let dom = rendered.text.dom
    #expect(dom.attribute(localName: "id", namespace: nil, of: element) == "inside")
  }

  @Test func keysMoveBetweenSnapPositions() async throws {
    try await load("snap-full-height.html")

    page.scroll(.lineDown)
    #expect(requested == 600)
    page.scroll(.pageDown)
    #expect(requested == 1200)
    page.scroll(.lineUp)
    #expect(requested == 600)
    page.scroll(.top)
    #expect(requested == 0)
  }

  @Test func resizingThePageKeepsItSnappedToTheSameElement() async throws {
    try await load("snap-full-height.html")
    page.scrollPositionDidChange(to: 1200)

    page.viewportDidChange(to: Size(width: 800, height: 400), scale: 1)

    try await wait { page.rendered?.contentSize.height == 1200 }
    #expect(requested == 800)
  }
}
