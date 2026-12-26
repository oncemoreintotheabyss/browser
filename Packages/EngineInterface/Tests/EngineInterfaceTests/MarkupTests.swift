import EngineInterface
import Foundation
import Testing

/// A page's HTML through the protocol, as the app asks for it.
@MainActor
struct MarkupTests {
  @Test
  func `a page with nothing loaded has no markup`() async {
    let page: any Page = RecordingPage()

    #expect(await page.markup() == nil)
  }

  @Test
  func `a loaded page gives its HTML`() async throws {
    let page: any Page = RecordingPage()
    page.load(try #require(URL(string: "https://example.test/")))

    #expect(await page.markup()?.contains("<title>example.test</title>") == true)
  }
}
