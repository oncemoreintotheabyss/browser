import DOM
import DocumentParser
import ScriptEngineInterface
import Style
import StyleOutput
import WebSecurity

/// `getComputedStyle()` for a page run through `WPTTestharness`: the page's tree styled whole
/// by Style (the user-agent stylesheet and the page's own `style` elements, at 800 by 600)
/// each time a script reads a value, less the inline styles the page's Content Security
/// Policies (`PagePolicies`) block at that moment.
///
/// Linked and imported stylesheets are not loaded, and a pseudo-element has no style.
final class PageComputedStyle: ComputedStyleReading {
  private let policies: PagePolicies

  /// The policies of the headers the server sends with the page.
  @MainActor
  init(servedHeaders: [HeaderEntry]) {
    policies = PagePolicies(servedHeaders: servedHeaders)
  }

  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    guard pseudoElement == nil else { return "" }
    let dom = tree.dom
    let document = dom.nodeDocument(of: element)
    // A page's scripts run on the main actor, which its policies are kept on.
    let list = MainActor.assumeIsolated { [policies] in policies.list(of: document, in: dom) }
    guard let style = Self.style(of: element, document: document, in: dom, policies: list) else {
      return ""
    }
    if let name = StyleProperty(rawValue: property) {
      return ComputedValueSerialization.resolvedValue(of: name, in: style)
    }
    return ComputedValueSerialization.value(ofShorthand: property, in: style)
      ?? ComputedValueSerialization.value(ofFlowRelative: property, in: style) ?? ""
  }

  private static func style(
    of element: NodeID, document: NodeID, in dom: DOMTree, policies: CSPList
  ) -> ComputedStyle? {
    let policy = PageInlineStyles(policies: policies)
    let author = DocumentStylesheets.authorStylesheets(in: dom, document: document, policy: policy)
    let styled = StyleResolver(
      stylesheets: [.userAgentHTML] + author,
      environment: MediaEnvironment(width: 800, height: 600)
    ).style(dom, document: document, policy: policy)
    return styled.styledNode(for: element).map { styled.tree.style(of: $0) }
  }
}

/// Which of a page's inline styles apply: "should element's inline behavior be blocked" for a
/// `style` element and for a `style` attribute.
private struct PageInlineStyles: InlineStylePolicy {
  let policies: CSPList

  func allowsStyleElement(_ element: NodeID, text: String, in tree: DOMTree) -> Bool {
    allows(element, type: .style, source: text, in: tree)
  }

  func allowsStyleAttribute(_ element: NodeID, value: String, in tree: DOMTree) -> Bool {
    allows(element, type: .styleAttribute, source: value, in: tree)
  }

  private func allows(
    _ element: NodeID, type: CSPInlineType, source: String, in tree: DOMTree
  ) -> Bool {
    let attributes = tree.attributes(of: element).map {
      CSPInlineElement.Attribute(name: $0.localName, value: $0.value)
    }
    let inline = CSPInlineElement(
      isScript: false, attributes: attributes, nonce: tree.attribute("nonce", of: element) ?? "")
    return !policies.shouldBlockInline(inline, type: type, source: source).isBlocked
  }
}
