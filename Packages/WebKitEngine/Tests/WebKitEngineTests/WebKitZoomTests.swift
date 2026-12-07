import EngineInterface
import Foundation
import Testing

@testable import WebKitEngine

/// Zoom in a WebKit page: CSS zoom on the root element, kept across
/// navigations.
@MainActor
struct WebKitZoomTests {
  let page = WebKitPage()

  @Test
  func `the zoom is applied to the document, and to the next one`() async throws {
    page.load(Fixture.first.url)
    try await wait { page.title == Fixture.first.title && !page.isLoading }

    page.zoom = 1.5
    try await waitForAppliedZoom("1.5")
    page.load(Fixture.second.url)
    try await wait { page.title == Fixture.second.title && !page.isLoading }

    try await waitForAppliedZoom("1.5")
  }

  @Test
  func `a zoom outside the range is limited`() {
    page.zoom = 50

    #expect(page.zoom == PageZoom.range.upperBound)
  }

  private func waitForAppliedZoom(_ expected: String) async throws {
    let clock = ContinuousClock()
    let deadline = clock.now + .seconds(10)
    while await page.appliedZoom() != expected, clock.now < deadline {
      try await Task.sleep(for: .milliseconds(20))
    }
    #expect(await page.appliedZoom() == expected)
  }
}
