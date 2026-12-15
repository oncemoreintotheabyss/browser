import DOM
import DocumentParser
import ScriptEngineInterface

/// No selectors: the cookiestore pages do not query the document.
struct NoPageSelectors: SelectorParsing {
  func parseSelectorList(_ text: String) throws(DOMError) -> any ElementSelector {
    throw .syntax
  }
}

/// No computed style: the cookiestore pages do not read it.
struct NoPageComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    ""
  }
}
