import DOM
import DocumentParser
import ScriptEngineInterface
import Testing

/// Base URLs that take the first `base` element's `href` as it is, unresolved, or the
/// document's URL: enough for an engine's tests to tell the two apart. The page's own
/// resolves the `href` against the fallback base URL.
@MainActor
final class FirstBaseHref: DocumentBaseURLs {
  func baseURL(of node: NodeID, in tree: DOMTree) -> String {
    let document = tree.nodeDocument(of: node)
    let base = tree.elements(withTagName: "base", in: document).first {
      tree.attribute(localName: "href", namespace: nil, of: $0) != nil
    }
    return base.flatMap { tree.attribute(localName: "href", namespace: nil, of: $0) }
      ?? tree.url(of: document)
  }
}

/// Selectors that never parse: these tests do not match anything.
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

@MainActor
@Suite struct DocumentBaseURLsTests {
  @Test func aHostHasBaseURLsOnlyWhenThePageGivesThem() {
    let without = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
    let with = DocumentHost(
      selectors: NoSelectors(), computedStyle: NoComputedStyle(), baseURLs: FirstBaseHref())

    #expect(without.baseURLs == nil)
    #expect(with.baseURLs != nil)
  }

  @Test func anyNodeAnswersForItsDocument() throws {
    var tree = DocumentTree()
    let document = tree.parseDocument("<base href='https://example.com/dir/'><p>text</p>")
    tree.dom.setURL("https://example.org/page.html", of: document)
    let paragraph = try #require(tree.dom.elements(withTagName: "p", in: document).first)
    let plain = tree.parseDocument("<p>no base</p>")
    tree.dom.setURL("https://example.org/plain.html", of: plain)

    let baseURLs = FirstBaseHref()

    #expect(baseURLs.baseURL(of: paragraph, in: tree.dom) == "https://example.com/dir/")
    #expect(baseURLs.baseURL(of: plain, in: tree.dom) == "https://example.org/plain.html")
  }
}
