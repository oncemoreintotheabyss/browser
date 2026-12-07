import DisplayList
import EngineInterface
import Foundation
import Testing
import Typesetting
import WebURL

@testable import SwiftEngine

/// A page driven the way the app drives it, against fixture pages served by
/// a fake transport and measured with the fixed width measurer.
@MainActor
@Suite struct SwiftPageTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )

  /// Sized as the content view sizes it, before anything loads.
  init() {
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
  }

  private func url(_ name: String) -> URL {
    URL(string: FixtureTransport.url(name).serialized)!
  }

  private func load(_ name: String) async throws {
    page.load(url(name))
    try await wait { !page.isLoading }
  }

  @Test func startsEmpty() {
    #expect(page.currentURL == nil)
    #expect(page.title.isEmpty)
    #expect(!page.isLoading && !page.canGoBack && !page.canGoForward)
    #expect(page.rendered == nil)
  }

  @Test func loadingShowsThePageAndItsTitle() async throws {
    page.load(url("first.html"))
    #expect(page.isLoading)
    try await wait { !page.isLoading }
    #expect(page.currentURL == url("first.html"))
    #expect(page.title == "The first page")
    #expect(page.estimatedProgress == 1)
    #expect(page.lastNavigationFailure == nil)
    #expect(page.rendered != nil)
    #expect(!page.canGoBack)
  }

  @Test func linkedAndImportedStylesheetsAreLoadedBeforeThePageIsShown() async throws {
    try await load("linked.html")
    // imported.css makes the div 2000 pixels tall and linked.css takes the
    // body's margin away; wrong-type.txt, served as text/plain, would make
    // it 5000.
    #expect(page.rendered?.contentSize.height == 2000)
  }

  @Test func clickingALinkLoadsItsAddress() async throws {
    try await load("first.html")
    page.activateLink(at: Point(x: 5, y: 10))
    try await wait { page.currentURL == url("second.html") && !page.isLoading }
    #expect(page.title == "Second page")
    #expect(page.canGoBack && !page.canGoForward)
  }

  @Test func backAndForwardMoveThroughTheHistory() async throws {
    try await load("first.html")
    try await load("second.html")
    page.goBack()
    try await wait { page.currentURL == url("first.html") && !page.isLoading }
    #expect(!page.canGoBack && page.canGoForward)
    page.goForward()
    try await wait { page.currentURL == url("second.html") && !page.isLoading }
    #expect(page.canGoBack && !page.canGoForward)
  }

  @Test func reloadingKeepsTheHistory() async throws {
    try await load("first.html")
    try await load("second.html")
    page.reload()
    try await wait { !page.isLoading }
    #expect(page.currentURL == url("second.html"))
    #expect(page.canGoBack && !page.canGoForward)
  }

  @Test func linksToOtherSchemesAreIgnored() async throws {
    try await load("first.html")
    page.activateLink(at: Point(x: 5, y: 50))
    #expect(!page.isLoading)
    #expect(page.currentURL == url("first.html"))
  }

  @Test func aPageFromTheNetworkCannotOpenAFile() async throws {
    try await load("links-to-a-file.html")
    page.activateLink(at: Point(x: 5, y: 10))
    #expect(!page.isLoading)
    page.hover(at: Point(x: 5, y: 10))
    #expect(page.hoveredLink == nil)
  }

  @Test func clickingBesideALinkDoesNothing() async throws {
    try await load("first.html")
    page.activateLink(at: Point(x: 700, y: 10))
    #expect(!page.isLoading)
  }

  @Test func hoveringOverALinkSaysWhereItGoes() async throws {
    try await load("first.html")
    page.hover(at: Point(x: 5, y: 10))
    #expect(page.hoveredLink == FixtureTransport.url("second.html"))
    page.hover(at: Point(x: 700, y: 10))
    #expect(page.hoveredLink == nil)
    page.hover(at: Point(x: 5, y: 10))
    page.hover(at: nil)
    #expect(page.hoveredLink == nil)
  }

  @Test func aFailedLoadKeepsThePreviousPage() async throws {
    try await load("first.html")
    page.load(url("missing.html"))
    #expect(page.lastNavigationFailure == nil)
    try await wait { !page.isLoading }
    #expect(page.lastNavigationFailure?.reason == .cannotFindHost)
    #expect(page.lastNavigationFailure?.url == url("missing.html"))
    #expect(page.currentURL == url("first.html"))
    #expect(!page.canGoBack)
  }

  @Test func theNextNavigationClearsAFailure() async throws {
    try await load("missing.html")
    #expect(page.lastNavigationFailure != nil)
    page.load(url("first.html"))
    #expect(page.lastNavigationFailure == nil)
  }

  @Test func stoppingReportsACancelledNavigation() async throws {
    let stalled = SwiftPage(fetcher: DocumentFetcher(transport: StalledTransport()))
    stalled.load(url("first.html"))
    #expect(stalled.isLoading)
    stalled.stopLoading()
    #expect(!stalled.isLoading)
    #expect(stalled.lastNavigationFailure?.reason == .cancelled)
    #expect(stalled.lastNavigationFailure?.url == url("first.html"))
  }

  @Test func aNewerNavigationWins() async throws {
    page.load(url("first.html"))
    page.load(url("second.html"))
    try await wait { !page.isLoading }
    #expect(page.currentURL == url("second.html"))
    #expect(!page.canGoBack)
  }

  @Test func aNewWidthLaysThePageOutAgain() async throws {
    try await load("first.html")
    page.viewportDidChange(to: Size(width: 300, height: 200), scale: 2)
    try await wait { page.rendered?.contentSize.width == 300 }
  }

  @Test func resizesWhileRenderingAreCoalescedIntoTheLatest() async throws {
    try await load("first.html")
    let shown = page.renderer.shownCount
    page.viewportDidChange(to: Size(width: 300, height: 200), scale: 1)
    page.viewportDidChange(to: Size(width: 310, height: 200), scale: 1)
    page.viewportDidChange(to: Size(width: 320, height: 200), scale: 1)
    try await wait { page.rendered?.contentSize.width == 320 && !page.renderer.isRendering }
    // The first width, already under way, then only the latest.
    #expect(page.renderer.shownCount == shown + 2)
  }

  @Test func anEmptyViewIsNotLaidOutFor() async throws {
    page.viewportDidChange(to: Size(width: 0, height: 0), scale: 2)
    try await load("first.html")
    #expect(page.rendered?.contentSize == Size(width: 800, height: 600))
  }

  @Test func aViewResizedWhileLoadingIsLaidOutAgain() async throws {
    page.load(url("first.html"))
    page.viewportDidChange(to: Size(width: 320, height: 200), scale: 1)
    try await wait { page.rendered?.contentSize.width == 320 && !page.isLoading }
  }
}
