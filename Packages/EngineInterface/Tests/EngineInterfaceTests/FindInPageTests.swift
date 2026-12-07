import EngineInterface
import Foundation
import Testing

/// Find in page through the protocol, as the app uses it.
@MainActor
struct FindInPageTests {
  @Test
  func `finding the same text again moves to the next match`() async throws {
    let page: any Page = RecordingPage()
    page.load(try #require(URL(string: "https://aaa.test/")))

    let first = await page.find("A", direction: .forward)
    let second = await page.find("A", direction: .forward)
    page.endFind()
    let afresh = await page.find("A", direction: .forward)

    #expect(first == FindResult(matchCount: 3, currentMatch: 0))
    #expect(second.currentMatch == 1)
    #expect(afresh.currentMatch == 0)
  }
}
