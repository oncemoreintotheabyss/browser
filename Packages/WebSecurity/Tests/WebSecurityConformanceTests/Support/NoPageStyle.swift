import DOM
import DocumentParser
import ScriptEngineInterface

/// No selectors: this package does not depend on a selector engine, so a page run through
/// `WPTTestharness` that queries its document fails where it does.
struct NoPageSelectors: SelectorParsing {
  func parseSelectorList(_ text: String) throws(DOMError) -> any ElementSelector {
    throw .syntax
  }
}

/// No computed style: this package does not depend on a style engine.
struct NoPageComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    ""
  }
}
