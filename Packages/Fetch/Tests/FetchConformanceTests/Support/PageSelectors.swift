import DOM
import ScriptEngineInterface
import Selectors
import Style

/// The page's selectors, as its scripts reach them through `querySelector()`, `matches()`,
/// and `closest()`: parsed by `SelectorParser`, matched over Style's `DOMSelectorTree`, as
/// Style's own pages have them.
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
