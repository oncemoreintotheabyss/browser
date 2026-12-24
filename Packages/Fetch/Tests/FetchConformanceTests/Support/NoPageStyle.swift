import DOM
import DocumentParser
import ScriptEngineInterface

/// No computed style: the pages Fetch runs through `WPTTestharness` do not read it.
struct NoPageComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    ""
  }
}
