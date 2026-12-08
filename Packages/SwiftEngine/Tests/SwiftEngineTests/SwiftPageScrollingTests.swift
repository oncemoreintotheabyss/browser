import DisplayList
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// Scroll restoration and fragment navigation, driven the way the app
/// drives a page: the content view reports where it is scrolled with
/// `scrollPositionDidChange(to:)` and follows `scrollRequest`. The page is
/// `anchors.html`, 4,180 pixels tall in an 800 by 600 viewport, so it
/// scrolls at most 3,580.
@MainActor
@Suite struct SwiftPageScrollingTests {
  private let transport = CountingTransport()
  private let page: SwiftPage

  init() {
    page = SwiftPage(
      fetcher: DocumentFetcher(transport: transport),
      textMeasurer: FixedWidthTextMeasurer()
    )
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
  }

  private func url(_ name: String) -> URL {
    URL(string: FixtureTransport.url(name).serialized)!
  }

  private func load(_ name: String) async throws {
    page.load(url(name))
    try await wait { !page.isLoading }
  }

  private var requested: Double? { page.scrollRequest?.position }

  @Test func aNewDocumentStartsAtTheTop() async throws {
    try await load("anchors.html")
    #expect(requested == 0)
  }

  @Test func aNewDocumentWithAFragmentScrollsToIt() async throws {
    try await load("anchors.html#middle")
    #expect(requested == 1120)
  }

  @Test func aFragmentThatMatchesNothingInANewDocumentLeavesItAtTheTop() async throws {
    try await load("anchors.html#nowhere")
    #expect(requested == 0)
  }

  @Test func goingBackRestoresTheScrollPosition() async throws {
    try await load("anchors.html")
    page.scrollPositionDidChange(to: 500)
    try await load("second.html")
    page.goBack()
    try await wait { page.currentURL == url("anchors.html") && !page.isLoading }
    #expect(requested == 500)
    page.goForward()
    try await wait { page.currentURL == url("second.html") && !page.isLoading }
    #expect(requested == 0)
  }

  @Test func reloadingRestoresTheScrollPosition() async throws {
    try await load("anchors.html")
    page.scrollPositionDidChange(to: 700)
    page.reload()
    try await wait { !page.isLoading && transport.count == 2 }
    #expect(requested == 700)
  }

  @Test func aRestoredPositionIsLimitedToHowFarThePageScrolls() async throws {
    try await load("anchors.html")
    page.scrollPositionDidChange(to: 9000)
    page.reload()
    try await wait { !page.isLoading && transport.count == 2 }
    #expect(requested == 3580)
  }

  @Test func aFragmentLinkScrollsWithoutFetching() async throws {
    try await load("anchors.html")
    page.activateLink(at: Point(x: 5, y: 10))
    #expect(!page.isLoading)
    #expect(page.currentURL == url("anchors.html#middle"))
    #expect(requested == 1120)
    #expect(page.canGoBack)
    #expect(transport.count == 1)
  }

  @Test func backAndForwardBetweenFragmentsOnlyScroll() async throws {
    try await load("anchors.html")
    page.activateLink(at: Point(x: 5, y: 10))
    page.goBack()
    #expect(!page.isLoading)
    #expect(page.currentURL == url("anchors.html"))
    #expect(requested == 0)
    page.goForward()
    #expect(page.currentURL == url("anchors.html#middle"))
    #expect(requested == 1120)
    #expect(transport.count == 1)
  }

  @Test func aTypedAddressThatDiffersOnlyInItsFragmentDoesNotFetch() async throws {
    try await load("anchors.html")
    page.load(url("anchors.html#named"))
    #expect(!page.isLoading)
    #expect(requested == 2140)
    page.load(url("anchors.html#"))
    #expect(requested == 0)
    #expect(page.currentURL == url("anchors.html#"))
    #expect(transport.count == 1)
  }

  @Test func aFragmentThatMatchesNothingStaysPutButIsInTheHistory() async throws {
    try await load("anchors.html")
    page.scrollPositionDidChange(to: 300)
    let before = page.scrollRequest
    page.activateLink(at: Point(x: 5, y: 70))
    #expect(page.currentURL == url("anchors.html#nowhere"))
    #expect(page.scrollRequest == before)
    #expect(page.canGoBack)
    page.goBack()
    #expect(page.currentURL == url("anchors.html"))
    #expect(requested == 300)
  }

  @Test func theSameAddressWithoutAFragmentFetchesAgain() async throws {
    try await load("anchors.html#middle")
    page.activateLink(at: Point(x: 5, y: 90))
    try await wait { !page.isLoading && transport.count == 2 }
    #expect(page.currentURL == url("anchors.html"))
    #expect(page.history.entries.count == 2)
  }

  @Test func keysScrollWithinThePage() async throws {
    try await load("anchors.html")
    page.scroll(.pageDown)
    #expect(requested == 525)
    page.scroll(.lineUp)
    #expect(requested == 485)
    page.scroll(.bottom)
    #expect(requested == 3580)
    page.scroll(.lineDown)
    #expect(requested == 3580)
    page.scroll(.top)
    page.scroll(.pageUp)
    #expect(requested == 0)
  }

  @Test func goingBackToAnotherDocumentsFragmentEntryFetchesOnceThenOnlyScrolls() async throws {
    try await load("anchors.html")
    page.activateLink(at: Point(x: 5, y: 10))
    try await load("second.html")
    page.goBack()
    try await wait { page.currentURL == url("anchors.html#middle") && !page.isLoading }
    #expect(requested == 1120)
    #expect(transport.count == 3)
    page.goBack()
    #expect(!page.isLoading)
    #expect(page.currentURL == url("anchors.html"))
    #expect(requested == 0)
    #expect(transport.count == 3)
  }
}
