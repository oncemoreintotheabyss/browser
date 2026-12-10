import DisplayList
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// A stylesheet that is slow to arrive does not hold the page back: the page is shown after a
/// time limit with the stylesheets that have arrived, and again when the rest land.
@MainActor
@Suite struct LateStylesheetTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer(),
    stylesheetTimeLimit: .milliseconds(50)
  )
  private let slowPage = URL(string: FixtureTransport.url("slow-stylesheet.html").serialized)!
  private let firstPage = URL(string: FixtureTransport.url("first.html").serialized)!

  init() {
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
  }

  private func showWithoutTheSlowStylesheet() async throws {
    page.load(slowPage)
    try await wait { page.rendered != nil }
  }

  @Test func aSlowStylesheetDoesNotHoldThePageBack() async throws {
    try await showWithoutTheSlowStylesheet()

    #expect(page.currentURL == slowPage)
    #expect(page.rendered?.contentSize.height == 600)
    #expect(page.isLoading)
  }

  @Test func thePageIsRenderedAgainWhenTheStylesheetArrives() async throws {
    try await showWithoutTheSlowStylesheet()

    try await wait { !page.isLoading }

    #expect(page.rendered?.contentSize.height == 2000)
    #expect(page.estimatedProgress == 1)
  }

  @Test func progressCountsTheStylesheetsThatHaveArrived() async throws {
    let address = URL(string: FixtureTransport.url("fast-and-hanging-stylesheets.html").serialized)!

    page.load(address)
    try await wait { page.rendered != nil }
    try await wait { page.estimatedProgress > 0.1 }

    // Two of the three fetches (linked.css and its import) have landed.
    #expect(page.estimatedProgress > 0.1 && page.estimatedProgress < 0.9)
    #expect(page.isLoading)
    page.stopLoading()
  }

  @Test func aNewNavigationDropsTheLateStylesheet() async throws {
    try await showWithoutTheSlowStylesheet()

    page.load(firstPage)
    try await wait { page.currentURL == firstPage && !page.isLoading }
    try await Task.sleep(for: FixtureTransport.slowDelay + .milliseconds(200))

    #expect(page.currentURL == firstPage)
    #expect(page.rendered?.contentSize.height == 600)
  }

  @Test func stoppingKeepsThePageAsShown() async throws {
    try await showWithoutTheSlowStylesheet()

    page.stopLoading()
    try await Task.sleep(for: FixtureTransport.slowDelay + .milliseconds(200))

    #expect(!page.isLoading)
    #expect(page.lastNavigationFailure == nil)
    #expect(page.rendered?.contentSize.height == 600)
  }
}
