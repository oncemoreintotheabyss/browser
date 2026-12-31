import DOM
import DocumentParser
import ScriptEngineInterface
import Style
import StyleOutput

/// `getComputedStyle()` for a page run through `WPTTestharness`: the page's tree styled whole
/// by Style (the user-agent stylesheet and the page's own `style` elements, at 800 by 600)
/// each time a script reads a value, less the inline styles its Content Security Policies
/// blocked as they were set (`PageInlineStyles`).
///
/// Linked and imported stylesheets are not loaded, and a pseudo-element has no style.
struct PageComputedStyle: ComputedStyleReading {
  let inlineStyles: PageInlineStyles

  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    // A page's scripts run on the main actor, which what was blocked is kept on.
    let policy = MainActor.assumeIsolated { inlineStyles.policy }
    guard pseudoElement == nil, let style = style(of: element, in: tree.dom, policy: policy)
    else { return "" }
    if let name = StyleProperty(rawValue: property) {
      return ComputedValueSerialization.resolvedValue(of: name, in: style)
    }
    return ComputedValueSerialization.value(ofShorthand: property, in: style)
      ?? ComputedValueSerialization.value(ofFlowRelative: property, in: style) ?? ""
  }

  private func style(
    of element: NodeID, in dom: DOMTree, policy: any InlineStylePolicy
  ) -> ComputedStyle? {
    let document = dom.nodeDocument(of: element)
    let author = DocumentStylesheets.authorStylesheets(in: dom, document: document, policy: policy)
    let styled = StyleResolver(
      stylesheets: [.userAgentHTML] + author,
      environment: MediaEnvironment(width: 800, height: 600)
    ).style(dom, document: document, policy: policy)
    return styled.styledNode(for: element).map { styled.tree.style(of: $0) }
  }
}
