import EngineInterface
import Foundation
import Observation
import Testing

/// A page's site icon reaches the app through the protocol.
@MainActor
struct PageIconTests {
  @Test
  func `a page has no icon until its engine has fetched one`() throws {
    let recordingPage = RecordingPage()
    let page: any Page = recordingPage
    let url = try #require(URL(string: "https://example.com/favicon.ico"))
    let icon = PageIcon(url: url, data: Data([0, 0, 1, 0]))
    let changes = ChangeCounter()
    #expect(page.icon == nil)

    withObservationTracking {
      _ = page.icon
    } onChange: {
      changes.increment()
    }
    recordingPage.show(icon)

    #expect(changes.count == 1)
    #expect(page.icon == icon)
  }
}
