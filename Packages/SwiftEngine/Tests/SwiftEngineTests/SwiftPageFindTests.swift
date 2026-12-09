import DisplayList
import EngineInterface
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// Find in page in a Swift page.
@MainActor
@Suite struct SwiftPageFindTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )

  private func loadFixture() async throws {
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
    page.load(URL(string: FixtureTransport.url("find.html").serialized)!)
    try await wait { !page.isLoading && page.rendered != nil }
  }

  @Test func matchesAreCountedIgnoringCaseAndTheFirstIsSelected() async throws {
    try await loadFixture()

    let result = await page.find("APPLE", direction: .forward)

    #expect(result == FindResult(matchCount: 3, currentMatch: 0))
    #expect(page.selectedText == "Apple")
  }

  @Test func theSameTextAgainStepsAndScrollsToTheMatch() async throws {
    try await loadFixture()

    _ = await page.find("apple", direction: .forward)
    let next = await page.find("apple", direction: .forward)

    #expect(next.currentMatch == 1)
    #expect(page.selectedText == "apple")
    #expect(page.scrollPosition > 1000)
  }

  @Test func endingFindDropsTheMatchAndStartsOver() async throws {
    try await loadFixture()

    _ = await page.find("apple", direction: .forward)
    _ = await page.find("apple", direction: .forward)
    page.endFind()
    let afresh = await page.find("apple", direction: .backward)

    #expect(afresh.currentMatch == 2)
    #expect(await page.find("", direction: .forward) == .none)
    #expect(page.selectedText.isEmpty)
  }
}
