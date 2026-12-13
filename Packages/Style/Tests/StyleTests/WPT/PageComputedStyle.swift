import DOM
import DocumentParser
import ScriptEngineInterface
import Style
import StyleOutput

/// `getComputedStyle()` for a page run through `WPTTestharness`: the page's tree styled
/// whole, as `SelectorsLangTests` styles it (the user-agent stylesheet and the page's own
/// `style` elements, at 800 by 600), each time a script reads a value, since a script may
/// have changed the tree since the last read.
///
/// Custom properties are not in `ComputedStyle`, so they read as empty.
struct PageComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    guard let name = StyleProperty(rawValue: property),
      let style = style(of: element, pseudoElement: pseudoElement, in: tree.dom)
    else { return "" }
    let value = ComputedValueSerialization.value(of: name, in: style)
    // The resolved value of a color property is its used value (CSSOM, section 9).
    guard value == "currentcolor" else { return value }
    return ComputedValueSerialization.value(of: .color, in: style)
  }

  private func style(of element: NodeID, pseudoElement: String?, in dom: DOMTree)
    -> ComputedStyle?
  {
    let styled = StyleResolver.styleDocument(
      dom, document: dom.nodeDocument(of: element),
      environment: MediaEnvironment(width: 800, height: 600))
    guard let node = styled.styledNode(for: element) else { return nil }
    guard let pseudoElement else { return styled.tree.style(of: node) }
    let name = pseudoElement.trimmingPrefix(while: { $0 == ":" })
    guard let generatedPseudoElement = StyleOutput.PseudoElement(rawValue: String(name)) else {
      return nil
    }
    let generated = styled.tree.children(of: node).first {
      styled.tree.origin(of: $0).pseudoElement == generatedPseudoElement
    }
    return generated.map { styled.tree.style(of: $0) }
  }
}
