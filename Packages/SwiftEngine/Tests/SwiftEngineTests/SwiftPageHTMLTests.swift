import DisplayList
import EngineInterface
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// A Swift page shown HTML it is given, at an address that is not fetched.
@MainActor
@Suite struct SwiftPageHTMLTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )
  /// The transport has nothing here, so fetching it would fail.
  private let address = URL(string: "https://example.test/article")!

  init() async throws {
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
    page.load(
      html: try String(contentsOf: Fixtures.page("given.html"), encoding: .utf8), baseURL: address)
    try await wait { !page.isLoading && page.rendered != nil }
  }

  @Test func thePageIsAtTheAddressGivenAndDidNotFail() {
    #expect(page.currentURL == address)
    #expect(page.title == "Given fixture")
    #expect(page.lastNavigationFailure == nil)
  }

  @Test func aPolicyInTheHTMLKeepsItsScriptsFromRunning() async {
    #expect(page.title == "Given fixture")
    #expect(await page.find("as it was given: naïve, 日本", direction: .forward).matchCount == 1)
    #expect(await page.find("The script ran", direction: .forward).matchCount == 0)
  }

  @Test func theSameAddressAgainShowsTheNewHTML() async throws {
    page.load(html: "<title>Another</title><p id=a>Text", baseURL: address.appending(fragment: "a"))
    try await wait { !page.isLoading && page.title == "Another" }

    #expect(await page.find("text", direction: .forward).matchCount == 1)
  }

  @Test func zoomAndSnapshotsWork() async {
    page.zoom = 1.5
    let region = CGRect(x: 0, y: 0, width: 400, height: 300)

    #expect(await page.snapshot(of: region, width: 200)?.width == 200)
  }
}

extension URL {
  fileprivate func appending(fragment: String) -> URL {
    var components = URLComponents(url: self, resolvingAgainstBaseURL: true)
    components?.fragment = fragment
    return components?.url ?? self
  }
}
