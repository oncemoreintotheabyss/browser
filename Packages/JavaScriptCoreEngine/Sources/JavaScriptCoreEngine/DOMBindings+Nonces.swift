import DOM

/// HTML's nonce hiding: an HTML, SVG, or MathML element with a `nonce` that becomes connected
/// to a document whose Content Security Policy came in a header has its content attribute
/// emptied, and keeps its [[CryptographicNonce]] slot, which `Bindings/HTMLOrSVGElement.js`
/// holds.
///
/// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#nonce-attributes
extension DOMBindings {
  /// Hides the nonces of the elements connected to the document since the last look, in
  /// tree order: the parser's, looked for before each script runs, and a script's, after each
  /// mutation. Without the page's `ContentSecurityPolicyDelivery`, it does not look.
  func hideConnectedNonces() {
    guard let delivery = host.policyDelivery, let document = host.document else { return }
    let dom = host.tree.dom
    let elements = dom.descendants(of: document).filter { Self.isNonceable($0, in: dom) }
    let newlyConnected = elements.filter { !connectedNonceables.contains($0) }
    connectedNonceables = Set(elements)
    let nonced = newlyConnected.filter { !Self.nonce(of: $0, in: dom).isEmpty }
    guard !nonced.isEmpty, delivery.hasHeaderDeliveredPolicy(document: document, in: dom)
    else { return }
    for element in nonced {
      shared.invokeMethod("keepNonce", withArguments: [handle(for: element)])
      host.tree.dom.setAttribute(Attribute(localName: "nonce", value: ""), on: element)
    }
  }

  private static func isNonceable(_ node: NodeID, in dom: DOMTree) -> Bool {
    let namespaces: [String?] = [.htmlNamespace, .mathMLNamespace, .svgNamespace]
    return namespaces.contains(dom.namespaceURI(of: node))
  }

  private static func nonce(of element: NodeID, in dom: DOMTree) -> String {
    dom.attribute(localName: "nonce", namespace: nil, of: element) ?? ""
  }
}
