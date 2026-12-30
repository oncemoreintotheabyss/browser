import DisplayList
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// A page opens scrolled to its initial scroll target: the first element with
/// `scroll-initial-target: nearest` that the page itself scrolls.
///
/// https://drafts.csswg.org/css-scroll-snap-2/#initial-scroll-target
@MainActor
@Suite struct InitialScrollTargetTests {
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

  @Test func aPageStartsAtItsFirstTargetLessItsMarginAndThePagesPadding() async throws {
    try await load("initial-target.html")

    // At 1100, less its margin of 15 and the page's padding, a tenth of 600.
    #expect(requested == 1025)
  }

  @Test func aFragmentWins() async throws {
    try await load("initial-target.html#second")

    #expect(requested == 2120)
  }

  @Test func aFragmentThatMatchesNothingDoesNot() async throws {
    try await load("initial-target.html#nowhere")

    #expect(requested == 1025)
  }

  @Test func aRestoredPositionWins() async throws {
    try await load("initial-target.html")
    page.scrollPositionDidChange(to: 300)
    page.reload()
    try await wait { !page.isLoading }

    #expect(requested == 300)
  }

  @Test func aTargetThatALateImagePushesDownIsScrolledToAgain() async throws {
    let address = FixtureTransport.url("initial-target-below-a-late-image.html").serialized
    page.load(try #require(URL(string: address)))
    try await wait { page.rendered != nil }
    // The page is 1080 tall before its image is in, too short to reach the target at 500.
    #expect(requested == 480)

    try await wait { !page.isLoading }

    #expect(requested == 544)
  }

  @Test func aReaderWhoHasScrolledAwayIsLeftWhereTheyAre() async throws {
    let address = FixtureTransport.url("initial-target-below-a-late-image.html").serialized
    page.load(try #require(URL(string: address)))
    try await wait { page.rendered != nil }
    page.scrollPositionDidChange(to: 100)

    try await wait { !page.isLoading }

    #expect(page.scrollPosition == 100)
  }
}
