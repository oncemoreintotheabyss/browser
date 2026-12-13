import CoreGraphics
import EngineInterface
import Foundation
import Testing

/// Snapshots through the protocol, as the app uses them.
@MainActor
struct SnapshotTests {
  @Test
  func `a page with nothing loaded has no snapshot`() async {
    let page: any Page = RecordingPage()

    let snapshot = await page.snapshot(
      of: CGRect(x: 0, y: 0, width: 1024, height: 1366), width: 400)

    #expect(snapshot == nil)
  }

  @Test
  func `a snapshot is as wide as asked, in the region's proportions`() async throws {
    let page: any Page = RecordingPage()
    page.load(try #require(URL(string: "https://example.test/")))

    let snapshot = await page.snapshot(of: CGRect(x: 0, y: 0, width: 1000, height: 500), width: 400)

    #expect(snapshot?.width == 400)
    #expect(snapshot?.height == 200)
  }
}
