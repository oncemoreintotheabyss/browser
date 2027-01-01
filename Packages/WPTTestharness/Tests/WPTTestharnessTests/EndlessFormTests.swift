import DOM
import DocumentParser
import Foundation
import JavaScriptCoreEngine
import ScriptEngineInterface
import Testing

@testable import WPTTestharness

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

/// A page that submits a form at each load of the frame it targets, which loads no more
/// documents than `PageFrames.maximumLoads`.
@MainActor
@Suite struct EndlessFormTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  @Test(.timeLimit(.minutes(1)))
  func aPageThatSubmitsAFormWithoutEndTimesOut() async throws {
    let root = Self.package.appending(path: "Tests/Fixtures/wpt")
    let fetcher = FixtureFileFetcher(root: root)
    let page = TestharnessPage(
      path: "endless-form.html", root: root,
      resources: Self.package.appending(path: "Suites/wpt/resources"))

    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(),
      computedStyle: NoComputedStyle(), urls: FoundationURLs(), forms: EmptyForms(),
      fetcher: fetcher)

    #expect(results.harnessStatus == .timeout)
    #expect(fetcher.requests.count == PageFrames.maximumLoads)
    #expect(fetcher.requests.allSatisfy { $0.method == "POST" })
  }
}
