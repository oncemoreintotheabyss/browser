import DOM
import Style
import WebSecurity

/// Which of a document's inline scripts and event handlers run and which of its inline styles
/// apply: its Content
/// Security Policy's answer to "should element's inline behavior be blocked?". The document's
/// elements were inserted by the parser, and the nonce is the `nonce` attribute's value as the
/// parser left it. Violations are not reported yet (#671).
///
/// https://w3c.github.io/webappsec-csp/#should-block-inline
struct DocumentInlinePolicy: InlineStylePolicy {
  let cspList: CSPList

  func allowsScript(_ element: NodeID, text: String, in tree: DOMTree) -> Bool {
    allows(element, type: .script, source: text, in: tree)
  }

  func allowsStyleElement(_ element: NodeID, text: String, in tree: DOMTree) -> Bool {
    allows(element, type: .style, source: text, in: tree)
  }

  func allowsStyleAttribute(_ element: NodeID, value: String, in tree: DOMTree) -> Bool {
    allows(element, type: .styleAttribute, source: value, in: tree)
  }

  func allowsEventHandler(_ element: NodeID, text: String, in tree: DOMTree) -> Bool {
    allows(element, type: .scriptAttribute, source: text, in: tree)
  }

  private func allows(_ element: NodeID, type: CSPInlineType, source: String, in tree: DOMTree)
    -> Bool
  {
    guard !cspList.policies.isEmpty else { return true }
    let inline = CSPInlineElement(
      isScript: tree.localName(of: element) == "script",
      attributes: tree.attributes(of: element).map {
        CSPInlineElement.Attribute(name: $0.localName, value: $0.value)
      },
      nonce: tree.attribute("nonce", of: element) ?? "",
      isParserInserted: true
    )
    return !cspList.shouldBlockInline(inline, type: type, source: source).isBlocked
  }
}
