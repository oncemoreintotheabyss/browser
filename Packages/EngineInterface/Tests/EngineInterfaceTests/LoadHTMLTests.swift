import EngineInterface
import Foundation
import Testing

/// HTML given to a page through the protocol, as Reader mode does.
@MainActor
struct LoadHTMLTests {
  @Test
  func `a page given HTML shows it at the address given`() throws {
    let recordingPage = RecordingPage()
    let page: any Page = recordingPage
    let url = try #require(URL(string: "https://example.test/article"))

    page.load(html: "<p>An article.</p>", baseURL: url)

    #expect(recordingPage.html == "<p>An article.</p>")
    #expect(page.currentURL == url)
  }
}
