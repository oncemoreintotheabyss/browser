import DOM
import DocumentParser
import ScriptEngineInterface
import Testing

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
@Suite struct DocumentHostTests {
  private func makeHost() -> DocumentHost {
    DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
  }

  @Test func aLentTreeIsTheHostsWhileTheBodyRuns() {
    let host = makeHost()
    var tree = DocumentTree()
    let document = tree.parseDocument("<p id=lent>")

    let found = host.lending(&tree) { host.tree.dom.element(withID: "lent", in: document) }

    #expect(found != nil)
  }

  @Test func aLentTreeComesBackWithWhatTheBodyChanged() {
    let host = makeHost()
    var tree = DocumentTree()
    let document = tree.parseDocument("<p id=lent>")

    host.lending(&tree) {
      guard let paragraph = host.tree.dom.element(withID: "lent", in: document) else { return }
      try? host.tree.dom.setAttribute("id", "changed", on: paragraph)
    }

    #expect(tree.dom.element(withID: "changed", in: document) != nil)
  }

  @Test func theHostHoldsNoTreeOnceItIsReturned() {
    let host = makeHost()
    var tree = DocumentTree()
    let document = tree.parseDocument("<p id=lent>")

    host.lending(&tree) {}

    #expect(host.tree.dom.isValid(document) == false)
  }
}
