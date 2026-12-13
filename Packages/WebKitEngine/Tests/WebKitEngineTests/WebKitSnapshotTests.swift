import CoreGraphics
import EngineInterface
import Foundation
import Testing

@testable import WebKitEngine

/// Snapshots of a WebKit page, which is never in a view here.
@MainActor
struct WebKitSnapshotTests {
  let page = WebKitPage()

  @Test
  func `a page with nothing loaded has no snapshot`() async {
    let snapshot = await page.snapshot(of: CGRect(x: 0, y: 0, width: 800, height: 600), width: 400)

    #expect(snapshot == nil)
  }

  @Test
  func `a loaded page's snapshot is as wide as asked, in the region's proportions`() async throws {
    page.load(Fixture.first.url)
    try await wait { page.title == Fixture.first.title && !page.isLoading }

    let snapshot = await page.snapshot(of: CGRect(x: 0, y: 0, width: 800, height: 600), width: 400)

    #expect(snapshot?.width == 400)
    #expect(snapshot?.height == 300)
  }
}
