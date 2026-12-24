import DOM
import DocumentParser
import ScriptEngineInterface
import Selectors
import SelectorsTestSupport

/// This package's selectors, as a page's scripts reach them through `querySelector()`,
/// `matches()`, and `closest()`: parsed by `SelectorParser`, matched by `SelectorMatcher`
/// over the page's tree.
struct PageSelectors: SelectorParsing {
  func parseSelectorList(_ text: String) throws(DOMError) -> any ElementSelector {
    guard let list = SelectorParser().parseSelectorList(text) else { throw .syntax }
    return ParsedSelectors(list: list)
  }
}

private struct ParsedSelectors: ElementSelector {
  let list: SelectorList

  /// A document has no scoping root of its own: `:scope` is then the root element, which is
  /// what the matcher takes no scope to mean.
  func matches(_ element: NodeID, scopingRoot: NodeID, in tree: DOMTree) -> Bool {
    let scope = tree.kind(of: scopingRoot) == .element ? scopingRoot : nil
    return SelectorMatcher(tree: DOMSelectorTree(tree: tree), scope: scope).matches(list, element)
  }
}

/// Computed style, which this package does not have: `Style` runs the pages that read it.
struct NoComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    ""
  }
}
