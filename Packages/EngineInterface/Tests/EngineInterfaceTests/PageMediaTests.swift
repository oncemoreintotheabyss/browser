import EngineInterface
import Foundation
import Testing

/// Holding a page's sound and video through the protocol.
@MainActor
struct PageMediaTests {
  @Test
  func `a page starts with its media free, and stays suspended across a navigation`() throws {
    let page: any Page = RecordingPage()
    #expect(!page.isMediaSuspended)

    page.isMediaSuspended = true
    page.load(try #require(URL(string: "https://example.com/")))

    #expect(page.isMediaSuspended)
  }
}
