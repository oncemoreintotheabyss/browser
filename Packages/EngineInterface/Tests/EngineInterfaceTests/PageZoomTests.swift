import EngineInterface
import Testing

/// Zoom through the protocol.
@MainActor
struct PageZoomTests {
  @Test
  func `a page starts at its own size and keeps the zoom it is given, within the range`() {
    let page: any Page = RecordingPage()
    #expect(page.zoom == 1)

    page.zoom = 1.5
    #expect(page.zoom == 1.5)
    page.zoom = 100
    #expect(page.zoom == PageZoom.range.upperBound)
  }
}
