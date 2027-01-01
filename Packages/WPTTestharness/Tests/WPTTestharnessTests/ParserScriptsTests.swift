import DOM
import DocumentParser
import Foundation
import JavaScriptCoreEngine
import ScriptEngineInterface
import Testing
import WPTTestharness

/// Selectors that never parse: the fixture page does not use them.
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

/// The external scripts in a page's markup go through the run's fetcher, except the harness's
/// own (#4066).
@MainActor
@Suite struct ParserScriptsTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  @Test func aScriptInTheMarkupIsFetchedAsAScript() async throws {
    let root = Self.package.appending(path: "Tests/Fixtures/wpt")
    let fetcher = FixtureFileFetcher(root: root)
    let page = TestharnessPage(
      path: "fetched-scripts.html", root: root,
      resources: Self.package.appending(path: "Suites/wpt/resources"))

    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      urls: FoundationURLs(), encodings: PageEncodings(), fetcher: fetcher)

    #expect(
      results.caseResults.map(\.outcome) == Array(repeating: .pass, count: 5),
      "\(results.caseResults)")
    let script = try #require(
      fetcher.requests.first { $0.url.hasSuffix("/support/fetched-script.js") })
    #expect(script.destination == "script")
    #expect(script.mode == "cors")
    #expect(script.origin == .tuple(TestharnessPage.origin))
    #expect(script.client?.url == page.url)
    #expect(!fetcher.requests.contains { $0.url.contains("/resources/") })
    #expect(!fetcher.requests.contains { $0.url.hasSuffix("/support/hosts.sub.js") })
  }
}
