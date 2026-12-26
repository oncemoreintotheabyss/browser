import EngineInterface
import Foundation
import Testing

@testable import WebKitEngine

/// A WebKit page shown HTML it is given, at an address that is not fetched.
@MainActor
struct WebKitLoadHTMLTests {
  let page = WebKitPage()
  let address: URL

  init() async throws {
    address = try #require(URL(string: "https://example.test/article"))
    page.load(html: try String(contentsOf: Fixture.given.url, encoding: .utf8), baseURL: address)
    try await wait { page.title == Fixture.given.title && !page.isLoading }
  }

  @Test
  func `the page is at the address given, and did not fail`() {
    #expect(page.currentURL == address)
    #expect(page.lastNavigationFailure == nil)
  }

  @Test
  func `a policy in the HTML keeps its scripts from running`() async {
    let text = await page.callScript("return document.getElementById('note').textContent;", [:])

    #expect(text as? String == "As it was given: naïve, 日本.")
    #expect(page.title == Fixture.given.title)
  }

  @Test
  func `find, zoom, and snapshots work, policy or not`() async throws {
    #expect(await page.find("given", direction: .forward).matchCount == 1)

    page.zoom = 1.5
    try await waitForZoom("1.5")

    let region = CGRect(x: 0, y: 0, width: 800, height: 600)
    #expect(await page.snapshot(of: region, width: 400)?.width == 400)
  }

  private func waitForZoom(_ expected: String) async throws {
    let deadline = ContinuousClock.now + .seconds(5)
    while await page.appliedZoom() != expected, ContinuousClock.now < deadline {
      try await Task.sleep(for: .milliseconds(20))
    }
    #expect(await page.appliedZoom() == expected)
  }
}
