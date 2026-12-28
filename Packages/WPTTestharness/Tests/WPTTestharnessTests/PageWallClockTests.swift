import DOM
import DocumentParser
import Foundation
import JavaScriptCoreEngine
import ScriptEngineInterface
import Testing

@testable import WPTTestharness

/// Selectors that never parse: the fixture pages do not use them.
private struct NoSelectors: SelectorParsing {
  func parseSelectorList(_ text: String) throws(DOMError) -> any ElementSelector {
    throw .syntax
  }
}

/// Computed style with no properties.
private struct NoComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    ""
  }
}

/// A run given a wall clock it does not move itself: the page's clock reads it, and the run
/// times its waits for the network on it, so a page's clock can be checked to the millisecond
/// whatever the machine's load (#3700).
@MainActor
@Suite struct PageWallClockTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  @Test func thePagesClockDoesNotCountTheTimeAFetchWaitsForTheNetwork() async throws {
    let clock = ManualWallClock()
    let page = TestharnessPage(
      path: "slow-fetch-clock.any.js", root: Self.package.appending(path: "Tests/Fixtures/wpt"),
      resources: Self.package.appending(path: "Suites/wpt/resources"), wallClock: clock)

    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      headerRules: PermissiveHeaderRules(), urls: FoundationURLs(), encodings: PageEncodings(),
      fetcher: ClockedFetcher(clock: clock))

    #expect(results.harnessStatus == .completed)
    #expect(results.caseResults.map(\.outcome) == [.pass, .pass, .pass], "\(results.caseResults)")
  }
}
