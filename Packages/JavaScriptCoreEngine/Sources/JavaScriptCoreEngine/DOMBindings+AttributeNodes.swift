import DOM

/// Native functions for `Attr` nodes and `NamedNodeMap`, through the DOM's own: an element's
/// attributes as nodes, `Element`'s `…AttributeNode…` methods, and
/// `Document.createAttribute()`. Attributes cross as ``AttributeHandles``' handles.
///
/// https://dom.spec.whatwg.org/#interface-attr
/// https://dom.spec.whatwg.org/#interface-namednodemap
extension DOMBindings {
  func installAttributeNodeFunctions() {
    installAttributeLookupFunctions()
    installAttributeChangeFunctions()
    installAttributeFieldFunctions()
  }

  private func installAttributeLookupFunctions() {
    // `attributeCount(element)`.
    define("attributeCount") { [unowned self] arguments in
      guard let element = arguments.node(0) else { return .number(0) }
      return .number(self.host.tree.dom.attributeCount(of: element))
    }
    // `attributeNodeAt(element, index)`.
    define("attributeNodeAt") { [unowned self] arguments in
      guard let element = arguments.node(0) else { return .attribute(nil) }
      return .attribute(self.host.tree.dom.attributeNode(at: arguments.integer(1), of: element))
    }
    // `attributeNode(element, qualifiedName)`.
    define("attributeNode") { [unowned self] arguments in
      guard let element = arguments.node(0) else { return .attribute(nil) }
      return .attribute(self.host.tree.dom.attributeNode(arguments.string(1), of: element))
    }
    // `attributeNodeNS(element, namespace, localName)`.
    define("attributeNodeNS") { [unowned self] arguments in
      guard let element = arguments.node(0) else { return .attribute(nil) }
      return .attribute(
        self.host.tree.dom.attributeNode(
          localName: arguments.string(2), namespace: arguments.optionalString(1), of: element))
    }
    // `attributeQualifiedNames(element)`.
    define("attributeQualifiedNames") { [unowned self] arguments in
      guard let element = arguments.node(0) else { return .strings([]) }
      return .strings(self.host.tree.dom.attributeNames(of: element))
    }
    // `createAttribute(document, localName)`.
    define("createAttribute") { [unowned self] arguments throws(DOMError) in
      guard let document = arguments.node(0) else { return .attribute(nil) }
      return .attribute(try self.host.tree.dom.createAttribute(arguments.string(1), in: document))
    }
    // `createAttributeNS(document, namespace, qualifiedName)`.
    define("createAttributeNS") { [unowned self] arguments throws(DOMError) in
      guard let document = arguments.node(0) else { return .attribute(nil) }
      return .attribute(
        try self.host.tree.dom.createAttribute(
          qualifiedName: arguments.string(2), namespace: arguments.optionalString(1),
          in: document))
    }
  }

  private func installAttributeChangeFunctions() {
    // `setAttributeNode(element, attribute)`: the attribute it replaced, or null.
    define("setAttributeNode") { [unowned self] arguments throws(DOMError) in
      guard let element = arguments.node(0), let attribute = arguments.attribute(1) else {
        return .attribute(nil)
      }
      let replaced = try self.host.tree.dom.setAttributeNode(attribute, on: element)
      self.attributeNodeChanged(attribute, of: element)
      return .attribute(replaced)
    }
    // `removeAttributeNode(element, attribute)`.
    define("removeAttributeNode") { [unowned self] arguments throws(DOMError) in
      guard let element = arguments.node(0), let attribute = arguments.attribute(1) else {
        throw .notFound
      }
      try self.host.tree.dom.removeAttributeNode(attribute, from: element)
      self.attributeNodeChanged(attribute, of: element, isRemoval: true)
      return .nothing
    }
    // `removeNamedAttributeNode(element, qualifiedName)`: the attribute removed.
    define("removeNamedAttributeNode") { [unowned self] arguments throws(DOMError) in
      guard let element = arguments.node(0) else { throw .notFound }
      let removed = try self.host.tree.dom.removeAttributeNode(
        named: arguments.string(1), from: element)
      self.attributeNodeChanged(removed, of: element, isRemoval: true)
      return .attribute(removed)
    }
    // `removeAttributeNodeNS(element, namespace, localName)`: the attribute removed.
    define("removeAttributeNodeNS") { [unowned self] arguments throws(DOMError) in
      guard let element = arguments.node(0) else { throw .notFound }
      let removed = try self.host.tree.dom.removeAttributeNode(
        localName: arguments.string(2), namespace: arguments.optionalString(1), from: element)
      self.attributeNodeChanged(removed, of: element, isRemoval: true)
      return .attribute(removed)
    }
    // `setAttributeValue(attribute, value)`.
    define("setAttributeValue") { [unowned self] arguments in
      guard let attribute = arguments.attribute(0) else { return .nothing }
      self.host.tree.dom.setValue(arguments.string(1), of: attribute)
      if let element = self.host.tree.dom.ownerElement(of: attribute) {
        self.attributeNodeChanged(attribute, of: element)
      }
      return .nothing
    }
  }

  private func installAttributeFieldFunctions() {
    // `attributeNamespace(attribute)`.
    define("attributeNamespace") { [unowned self] arguments in
      .string(arguments.attribute(0).flatMap { self.host.tree.dom.attribute(of: $0).namespace })
    }
    // `attributePrefix(attribute)`.
    define("attributePrefix") { [unowned self] arguments in
      .string(arguments.attribute(0).flatMap { self.host.tree.dom.attribute(of: $0).prefix })
    }
    // `attributeLocalName(attribute)`.
    define("attributeLocalName") { [unowned self] arguments in
      .string(arguments.attribute(0).map { self.host.tree.dom.attribute(of: $0).localName })
    }
    // `attributeValue(attribute)`.
    define("attributeValue") { [unowned self] arguments in
      .string(arguments.attribute(0).map { self.host.tree.dom.attribute(of: $0).value })
    }
    // `attributeOwnerElement(attribute)`.
    define("attributeOwnerElement") { [unowned self] arguments in
      .node(arguments.attribute(0).flatMap { self.host.tree.dom.ownerElement(of: $0) })
    }
    // `attributeDocument(attribute)`.
    define("attributeDocument") { [unowned self] arguments in
      .node(arguments.attribute(0).map { self.host.tree.dom.nodeDocument(of: $0) })
    }
  }

  /// Lets what watches an attribute in no namespace know that `attribute` changed on
  /// `element`, as `setAttribute()` does.
  private func attributeNodeChanged(
    _ attribute: AttributeNodeID, of element: NodeID, isRemoval: Bool = false
  ) {
    let value = host.tree.dom.attribute(of: attribute)
    guard value.namespace == nil else { return }
    attributeChanged(value.localName, of: element, isRemoval: isRemoval)
  }
}
