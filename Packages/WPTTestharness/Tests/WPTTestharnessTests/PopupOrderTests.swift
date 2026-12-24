import DOM
import DocumentParser
import Foundation
import JavaScriptCoreEngine
import ScriptEngineInterface
import Testing
import WPTTestharness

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

/// Popup windows' documents load in the order the page opened them, whichever answer the
/// network gives first, so a page that counts its popups' messages, as wpt's
/// `fetch/metadata/window-open.https.sub.html` does, sees the same order on every run (#2905).
@MainActor
@Suite struct PopupOrderTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  @Test func popupsLoadInTheOrderTheyWereOpened() async throws {
    let root = Self.package.appending(path: "Tests/Fixtures/wpt")
    let page = TestharnessPage(
      path: "popup-order.any.js", root: root,
      resources: Self.package.appending(path: "Suites/wpt/resources"))
    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      urls: FoundationURLs(), encodings: PageEncodings(), fetcher: FirstLastFetcher(root: root))

    #expect(results.harnessStatus == .completed)
    #expect(results.caseResults.map(\.outcome) == [.pass], "\(results.caseResults)")
  }
}
