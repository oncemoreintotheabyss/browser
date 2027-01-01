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

/// A page whose own document comes through the run's fetcher (#4048).
@MainActor
@Suite struct OwnDocumentTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
  private static let root = package.appending(path: "Tests/Fixtures/wpt")

  /// The page at `path`, run with its document from `fetcher`. The page's checkout is a folder
  /// that does not have the file, so only the fetcher can have given it.
  private func run(_ path: String, fetcher: FixtureFileFetcher) async throws -> TestharnessResults {
    let page = TestharnessPage(
      path: path, root: Self.root.appending(path: "support"),
      resources: Self.package.appending(path: "Suites/wpt/resources"))
    return try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(),
      computedStyle: NoComputedStyle(), urls: FoundationURLs(), forms: EmptyForms(),
      fetchesDocument: true, fetcher: fetcher)
  }

  @Test func theDocumentIsFetchedAsANavigation() async throws {
    let fetcher = FixtureFileFetcher(root: Self.root)

    let results = try await run("own-document.html", fetcher: fetcher)

    #expect(results.caseResults.map(\.outcome) == [.pass], "\(results.caseResults)")
    let request = try #require(fetcher.requests.first)
    #expect(request.url == TestharnessPage.origin + "/own-document.html")
    #expect(request.mode == "navigate")
    #expect(request.credentials == "include")
    #expect(request.destination == "document")
    #expect(request.client == nil)
    #expect(fetcher.requests.count == 2)
  }

  @Test(.timeLimit(.minutes(1)))
  func theDocumentCountsTowardsTheMostARunLoads() async throws {
    let fetcher = FixtureFileFetcher(root: Self.root)

    let results = try await run("endless-form.html", fetcher: fetcher)

    #expect(results.harnessStatus == .timeout)
    #expect(fetcher.requests.count == PageFrames.maximumLoads)
  }
}
