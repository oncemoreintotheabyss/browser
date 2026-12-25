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

/// A base URL that is the same for every document: enough to show that the page's base URLs
/// reach its realm.
private final class FixedBaseURLs: DocumentBaseURLs {
  func baseURL(of node: NodeID, in tree: DOMTree) -> String {
    "https://base.example/"
  }
}

/// JavaScriptCore, keeping the document host of each realm it makes.
@MainActor
private final class HostWatchingEngine: PageScriptEngine {
  private let engine = JavaScriptCoreEngine()
  private(set) var hosts: [DocumentHost] = []

  func makeWindowRealm(console: @escaping ConsoleSink, document: DocumentHost?) -> any ScriptRealm {
    if let document { hosts.append(document) }
    return engine.makeWindowRealm(console: console, document: document)
  }
}

/// The document base URLs a page is given reach the host its realm is made with, so the
/// engine can resolve URLs against `<base href>`.
@MainActor
@Suite struct PageBaseURLsTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  private let page = TestharnessPage(
    path: "asynchronous.html", root: Self.package.appending(path: "Tests/Fixtures/wpt"),
    resources: Self.package.appending(path: "Suites/wpt/resources"))

  @Test func aRunGivesItsHostTheBaseURLs() throws {
    let engine = HostWatchingEngine()
    let baseURLs = FixedBaseURLs()

    _ = try page.run(
      engine: engine, selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      baseURLs: baseURLs)

    #expect(engine.hosts.first?.baseURLs === baseURLs)
  }

  @Test func aRunWithAFetcherGivesItsHostTheBaseURLs() async throws {
    let engine = HostWatchingEngine()
    let baseURLs = FixedBaseURLs()

    _ = try await page.run(
      engine: engine, selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      baseURLs: baseURLs, fetcher: FixtureFileFetcher(root: Self.package))

    #expect(engine.hosts.first?.baseURLs === baseURLs)
  }
}
