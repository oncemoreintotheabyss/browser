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

/// A `.xht`, `.xhtml`, or `.xml` page is parsed as XML, as the server's content type for it
/// makes a browser do, its scripts run as the XML parser reaches them (#1416).
@MainActor
@Suite struct XMLPageTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  @Test func anXHTMLPageIsParsedAsXML() throws {
    let page = TestharnessPage(
      path: "xml-page.xhtml", root: Self.package.appending(path: "Tests/Fixtures/wpt"),
      resources: Self.package.appending(path: "Suites/wpt/resources"))
    let results = try page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle())

    #expect(results.harnessStatus == .completed)
    #expect(results.caseResults.map(\.outcome) == [.pass, .pass], "\(results.caseResults)")
  }

  private static let fixtures = package.appending(path: "Tests/Fixtures/wpt")

  private static let framesPage = TestharnessPage(
    path: "xml-frames.html", root: fixtures,
    resources: package.appending(path: "Suites/wpt/resources"))

  /// A frame's document read from the checkout is parsed as its file's extension says (#2925).
  @Test func anIframesXHTMLDocumentFromTheCheckoutIsParsedAsXML() throws {
    let results = try Self.framesPage.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      urls: FoundationURLs())

    #expect(results.caseResults.map(\.outcome) == [.pass], "\(results.caseResults)")
  }

  /// A frame's fetched document is parsed as its URL's extension says, as wptserve's content
  /// type for the file would make a browser do (#2925).
  @Test func anIframesFetchedXHTMLDocumentIsParsedAsXML() async throws {
    let results = try await Self.framesPage.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      headerRules: PermissiveHeaderRules(), urls: FoundationURLs(), encodings: PageEncodings(),
      fetcher: FixtureFileFetcher(root: Self.fixtures))

    #expect(results.caseResults.map(\.outcome) == [.pass], "\(results.caseResults)")
  }
}
