import DOM
import DocumentParser
import ScriptEngineInterface

/// No selectors: the pages this package runs through `WPTTestharness` do not query the
/// document.
struct NoPageSelectors: SelectorParsing {
  func parseSelectorList(_ text: String) throws(DOMError) -> any ElementSelector {
    throw .syntax
  }
}

/// No computed style: the pages this package runs through `WPTTestharness` do not read it.
struct NoPageComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    ""
  }
}
