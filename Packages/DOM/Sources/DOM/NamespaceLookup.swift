import Infra

/// Finding the namespace a prefix is bound to, and a prefix bound to a
/// namespace, from the elements' own names and their `xmlns` attributes.
///
/// https://dom.spec.whatwg.org/#locate-a-namespace
extension DOMTree {
  /// The namespace `prefix` is bound to where `node` is, as
  /// `Node.lookupNamespaceURI()` returns it. The empty prefix means none.
  ///
  /// https://dom.spec.whatwg.org/#dom-node-lookupnamespaceuri
  public func lookupNamespaceURI(_ prefix: String?, of node: NodeID) -> String? {
    locateNamespace(prefix == "" ? nil : prefix, from: namespaceElement(for: node))
  }

  /// The namespace `prefix` is bound to on the element of `attribute`, or nil
  /// when it has none.
  ///
  /// https://dom.spec.whatwg.org/#dom-node-lookupnamespaceuri
  public func lookupNamespaceURI(_ prefix: String?, of attribute: AttributeNodeID) -> String? {
    locateNamespace(prefix == "" ? nil : prefix, from: ownerElement(of: attribute))
  }

  /// Whether `namespace` is the default namespace where `node` is, as
  /// `Node.isDefaultNamespace()` decides. The empty namespace means none.
  ///
  /// https://dom.spec.whatwg.org/#dom-node-isdefaultnamespace
  public func isDefaultNamespace(_ namespace: String?, of node: NodeID) -> Bool {
    locateNamespace(nil, from: namespaceElement(for: node)) == (namespace == "" ? nil : namespace)
  }

  /// Whether `namespace` is the default namespace on the element of
  /// `attribute`.
  ///
  /// https://dom.spec.whatwg.org/#dom-node-isdefaultnamespace
  public func isDefaultNamespace(_ namespace: String?, of attribute: AttributeNodeID) -> Bool {
    locateNamespace(nil, from: ownerElement(of: attribute)) == (namespace == "" ? nil : namespace)
  }

  /// A prefix bound to `namespace` where `node` is, as `Node.lookupPrefix()`
  /// returns it.
  ///
  /// https://dom.spec.whatwg.org/#dom-node-lookupprefix
  public func lookupPrefix(_ namespace: String?, of node: NodeID) -> String? {
    guard let namespace, !namespace.isEmpty else { return nil }
    return locatePrefix(namespace, from: namespaceElement(for: node))
  }

  /// A prefix bound to `namespace` on the element of `attribute`.
  ///
  /// https://dom.spec.whatwg.org/#dom-node-lookupprefix
  public func lookupPrefix(_ namespace: String?, of attribute: AttributeNodeID) -> String? {
    guard let namespace, !namespace.isEmpty else { return nil }
    return locatePrefix(namespace, from: ownerElement(of: attribute))
  }

  /// The element whose names and attributes answer for `node`: the element
  /// itself, a document's document element, nothing for a doctype or a
  /// fragment, and otherwise the parent element.
  private func namespaceElement(for node: NodeID) -> NodeID? {
    switch kind(of: node) {
    case .element: node
    case .document: children(of: node).first { kind(of: $0) == .element }
    case .documentFragment, .documentType: nil
    case .cdataSection, .comment, .processingInstruction, .text: parentElement(of: node)
    }
  }

  /// https://dom.spec.whatwg.org/#locate-a-namespace
  private func locateNamespace(_ prefix: String?, from start: NodeID?) -> String? {
    var current = start
    while let element = current, let payload = elementPayload(of: element) {
      if prefix == "xml" { return .xmlNamespace }
      if prefix == "xmlns" { return .xmlnsNamespace }
      let record = elements[payload]
      if let namespace = record.namespace, record.prefix == prefix { return namespace }
      let declaration = attributeSlots(ofElementAt: payload).first {
        guard $0.namespace == .xmlnsNamespace else { return false }
        guard let prefix else { return $0.prefix == nil && $0.localName == "xmlns" }
        return $0.prefix == "xmlns" && $0.localName == prefix
      }
      if let declaration { return declaration.value.isEmpty ? nil : declaration.value }
      current = parentElement(of: element)
    }
    return nil
  }

  /// https://dom.spec.whatwg.org/#locate-a-namespace-prefix
  private func locatePrefix(_ namespace: String, from start: NodeID?) -> String? {
    var current = start
    while let element = current, let payload = elementPayload(of: element) {
      let record = elements[payload]
      if record.namespace == namespace, let prefix = record.prefix { return prefix }
      let declaration = attributeSlots(ofElementAt: payload).first {
        $0.prefix == "xmlns" && $0.value == namespace
      }
      if let declaration { return declaration.localName }
      current = parentElement(of: element)
    }
    return nil
  }

  /// The parent of `node` when it is an element.
  ///
  /// https://dom.spec.whatwg.org/#parent-element
  private func parentElement(of node: NodeID) -> NodeID? {
    guard let parent = parent(of: node), kind(of: parent) == .element else { return nil }
    return parent
  }
}
