import EngineInterface
import Foundation
import Testing
import WebKitEngine

/// Find in page in a WebKit page.
@MainActor
struct WebKitFindTests {
  let page: any Page = WebKitEngine().makePage()

  private func loadFixture() async throws {
    page.load(Fixture.find.url)
    try await wait { page.title == Fixture.find.title && !page.isLoading }
  }

  @Test
  func `matches are counted ignoring case, and not in scripts`() async throws {
    try await loadFixture()

    let result = await page.find("APPLE", direction: .forward)

    #expect(result == FindResult(matchCount: 3, currentMatch: 0))
  }

  @Test
  func `the same text again steps through the matches, both ways`() async throws {
    try await loadFixture()

    _ = await page.find("apple", direction: .forward)
    let next = await page.find("apple", direction: .forward)
    let previous = await page.find("apple", direction: .backward)
    let wrapped = await page.find("apple", direction: .backward)

    #expect(next.currentMatch == 1)
    #expect(previous.currentMatch == 0)
    #expect(wrapped.currentMatch == 2)
  }

  @Test
  func `ending find starts the next search over, and empty text finds nothing`() async throws {
    try await loadFixture()

    _ = await page.find("apple", direction: .forward)
    _ = await page.find("apple", direction: .forward)
    page.endFind()
    let afresh = await page.find("apple", direction: .forward)
    let empty = await page.find("", direction: .forward)

    #expect(afresh.currentMatch == 0)
    #expect(empty == .none)
  }
}
