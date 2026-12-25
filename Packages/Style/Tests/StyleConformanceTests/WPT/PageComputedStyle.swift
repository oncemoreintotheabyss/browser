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
/// Custom properties are not in `ComputedStyle`: they come from `StyledDocument`, and read as
/// empty on a pseudo-element.
struct PageComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    if property.hasPrefix("--") {
      guard pseudoElement == nil else { return "" }
      let styled = StyleResolver.styleDocument(
        tree.dom, document: tree.dom.nodeDocument(of: element),
        environment: MediaEnvironment(width: 800, height: 600))
      return styled.customPropertyValue(property, of: element) ?? ""
    }
    let name = StyleProperty(rawValue: property)
    // Styling the page is slow: only for a property there is a value of.
    let isShorthand =
      ComputedValueSerialization.value(ofShorthand: property, in: .initial) != nil
    let isFlowRelative =
      ComputedValueSerialization.value(ofFlowRelative: property, in: .initial) != nil
    guard name != nil || isShorthand || isFlowRelative,
      let style = style(of: element, pseudoElement: pseudoElement, in: tree.dom)
    else { return "" }
    guard let name else {
      return ComputedValueSerialization.value(ofShorthand: property, in: style)
        ?? ComputedValueSerialization.value(ofFlowRelative: property, in: style) ?? ""
    }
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
