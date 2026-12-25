import DOM

/// Native functions that compare nodes and look up namespaces, through the DOM's own
/// algorithms: `compareDocumentPosition()`, `isEqualNode()`, `lookupNamespaceURI()`,
/// `lookupPrefix()`, and `isDefaultNamespace()`, for the tree's nodes and for `Attr` nodes.
///
/// https://dom.spec.whatwg.org/#interface-node
extension DOMBindings {
  func installNodeComparisonFunctions() {
    define("compareDocumentPosition") { [unowned self] arguments in
      guard let node = arguments.node(0), let other = arguments.node(1) else { return .number(0) }
      let position = self.host.tree.dom.compareDocumentPosition(of: node, with: other)
      return .number(Int(position.rawValue))
    }
    define("isEqualNode") { [unowned self] arguments in
      guard let node = arguments.node(0), let other = arguments.node(1) else {
        return .boolean(false)
      }
      return .boolean(self.host.tree.dom.isEqualNode(node, to: other))
    }
    define("lookupNamespaceURI") { [unowned self] arguments in
      guard let node = arguments.node(0) else { return .string(nil) }
      return .string(self.host.tree.dom.lookupNamespaceURI(arguments.optionalString(1), of: node))
    }
    define("lookupPrefix") { [unowned self] arguments in
      guard let node = arguments.node(0) else { return .string(nil) }
      return .string(self.host.tree.dom.lookupPrefix(arguments.optionalString(1), of: node))
    }
    define("isDefaultNamespace") { [unowned self] arguments in
      guard let node = arguments.node(0) else { return .boolean(false) }
      return .boolean(self.host.tree.dom.isDefaultNamespace(arguments.optionalString(1), of: node))
    }
    installAttributeComparisonFunctions()
  }

  /// The same, for an `Attr`, which crosses as an attribute handle.
  private func installAttributeComparisonFunctions() {
    define("attributeIsEqualNode") { [unowned self] arguments in
      guard let attribute = arguments.attribute(0), let other = arguments.attribute(1) else {
        return .boolean(false)
      }
      return .boolean(self.host.tree.dom.isEqualNode(attribute, to: other))
    }
    define("attributeLookupNamespaceURI") { [unowned self] arguments in
      guard let attribute = arguments.attribute(0) else { return .string(nil) }
      return .string(
        self.host.tree.dom.lookupNamespaceURI(arguments.optionalString(1), of: attribute))
    }
    define("attributeLookupPrefix") { [unowned self] arguments in
      guard let attribute = arguments.attribute(0) else { return .string(nil) }
      return .string(self.host.tree.dom.lookupPrefix(arguments.optionalString(1), of: attribute))
    }
    define("attributeIsDefaultNamespace") { [unowned self] arguments in
      guard let attribute = arguments.attribute(0) else { return .boolean(false) }
      return .boolean(
        self.host.tree.dom.isDefaultNamespace(arguments.optionalString(1), of: attribute))
    }
  }
}
