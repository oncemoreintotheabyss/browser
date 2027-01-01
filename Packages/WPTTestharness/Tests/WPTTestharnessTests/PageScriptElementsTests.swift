import DOM
import DocumentParser
import Foundation
import ScriptEngineInterface
import Testing

@testable import WPTTestharness

/// Selectors that never parse: no script runs here.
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

/// What a script element a script inserts puts on the request that fetches it.
@MainActor
@Suite struct PageScriptElementsTests {
  private static let fixtures = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent()
    .appending(path: "Fixtures/wpt")

  @Test func aScriptsRequestCarriesTheBlobItsURLNamed() throws {
    let url = "blob:https://example.org/6d1f1c7e-0d6f-4c7e-9d0e-3b1f8a5c2e47"
    var tree = DocumentTree()
    let document = tree.parseDocument("<script src='\(url)'></script>")
    let element = try #require(
      tree.dom.elements(withLocalName: "script", namespace: .htmlNamespace, in: document).first)
    let host = DocumentHost(
      tree: tree, document: document, selectors: NoSelectors(), computedStyle: NoComputedStyle())
    let fetcher = FixtureFileFetcher(root: Self.fixtures)
    let scripts = PageScriptElements(
      page: TestharnessPage(path: "inserted-scripts.any.js", root: Self.fixtures),
      timers: VirtualTimers(), fetches: PageFetches(fetcher: fetcher))
    let blob = ResourceBlob(bytes: Array("1 + 1".utf8), type: "text/javascript")

    scripts.prepareScript(
      ScriptElementPreparation(
        element: element, sourceURL: url, blobURLEntry: blob, run: { _ in }, finish: { _ in }),
      in: host)

    #expect(fetcher.requests.map(\.url) == [url])
    #expect(fetcher.requests.map(\.blobURLEntry) == [blob])
  }
}
