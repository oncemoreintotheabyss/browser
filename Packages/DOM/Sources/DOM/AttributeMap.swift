/// An element's attributes as `Attr` nodes: what `Element.attributes` (a
/// `NamedNodeMap`) and the `…AttributeNode…` methods of `Element` do.
///
/// Reading an attribute as a node is a mutation: the first read makes the
/// `Attr` node, so that every later read returns the same one.
///
/// https://dom.spec.whatwg.org/#interface-namednodemap
extension DOMTree {
  /// How many attributes `element` has, as `NamedNodeMap.length` returns it.
  /// Zero when `element` is not an element.
  ///
  /// https://dom.spec.whatwg.org/#dom-namednodemap-length
  public func attributeCount(of element: NodeID) -> Int {
    guard let payload = elementPayload(of: element) else { return 0 }
    return Int(elements[payload].attributeCount)
  }

  /// The attribute at `index` of `element`, as `NamedNodeMap.item()` returns
  /// it, or nil when there is none.
  ///
  /// https://dom.spec.whatwg.org/#dom-namednodemap-item
  public mutating func attributeNode(at index: Int, of element: NodeID) -> AttributeNodeID? {
    guard let payload = elementPayload(of: element),
      index >= 0, index < Int(elements[payload].attributeCount)
    else { return nil }
    return attributeNode(forSlot: index, of: element, payload: payload)
  }

  /// The first attribute of `element` whose qualified name is
  /// `qualifiedName`, as `Element.getAttributeNode()` and
  /// `NamedNodeMap.getNamedItem()` return it. An HTML element in an HTML
  /// document lowercases `qualifiedName` first.
  ///
  /// https://dom.spec.whatwg.org/#dom-element-getattributenode
  public mutating func attributeNode(
    _ qualifiedName: String,
    of element: NodeID
  ) -> AttributeNodeID? {
    guard let payload = elementPayload(of: element),
      let index = attributeIndex(qualifiedName: qualifiedName, of: element)
    else { return nil }
    return attributeNode(forSlot: index, of: element, payload: payload)
  }

  /// The attribute of `element` with this namespace and local name, as
  /// `Element.getAttributeNodeNS()` and `NamedNodeMap.getNamedItemNS()`
  /// return it.
  ///
  /// https://dom.spec.whatwg.org/#dom-element-getattributenodens
  public mutating func attributeNode(
    localName: String,
    namespace: String?,
    of element: NodeID
  ) -> AttributeNodeID? {
    guard let payload = elementPayload(of: element),
      let index = attributeIndex(localName: localName, namespace: namespace, of: element)
    else { return nil }
    return attributeNode(forSlot: index, of: element, payload: payload)
  }

  /// Gives `attribute` to `element`, as `Element.setAttributeNode()`,
  /// `setAttributeNodeNS()`, and `NamedNodeMap.setNamedItem()` do. An
  /// attribute of `element` with the same namespace and local name is
  /// replaced in place and returned, without its element. Does nothing when
  /// `element` is not an element.
  ///
  /// Throws `inUseAttribute` when `attribute` belongs to another element.
  ///
  /// https://dom.spec.whatwg.org/#concept-element-attributes-set
  @discardableResult
  public mutating func setAttributeNode(
    _ attribute: AttributeNodeID,
    on element: NodeID
  ) throws(DOMError) -> AttributeNodeID? {
    let record = attributeNodes[Int(attribute.index)]
    if let owner = record.ownerElement {
      guard owner == element else { throw .inUseAttribute }
      return attribute
    }
    guard let payload = elementPayload(of: element) else { return nil }
    let existing = attributeIndex(
      localName: record.attribute.localName,
      namespace: record.attribute.namespace,
      of: element
    )
    guard let existing else {
      appendAttribute(record.attribute, to: element, payload: payload)
      attach(attribute, to: element)
      return nil
    }
    let replaced = attributeNode(forSlot: existing, of: element, payload: payload)
    detach(replaced, keeping: attributeSlot(existing, ofElementAt: payload))
    replaceAttribute(at: existing, of: element, payload: payload, with: record.attribute)
    attach(attribute, to: element)
    return replaced
  }

  /// Removes `attribute` from `element`, as `Element.removeAttributeNode()`
  /// does. It keeps its value.
  ///
  /// Throws `notFound` when `attribute` is not an attribute of `element`.
  ///
  /// https://dom.spec.whatwg.org/#dom-element-removeattributenode
  public mutating func removeAttributeNode(
    _ attribute: AttributeNodeID,
    from element: NodeID
  ) throws(DOMError) {
    let record = attributeNodes[Int(attribute.index)]
    guard record.ownerElement == element, let payload = elementPayload(of: element),
      let index = attributeIndex(
        localName: record.attribute.localName,
        namespace: record.attribute.namespace,
        of: element
      )
    else { throw .notFound }
    _ = removeAttribute(at: index, of: element, payload: payload)
  }

  /// Removes the first attribute of `element` whose qualified name is
  /// `qualifiedName` and returns it, as `NamedNodeMap.removeNamedItem()`
  /// does.
  ///
  /// Throws `notFound` when there is none.
  ///
  /// https://dom.spec.whatwg.org/#dom-namednodemap-removenameditem
  @discardableResult
  public mutating func removeAttributeNode(
    named qualifiedName: String,
    from element: NodeID
  ) throws(DOMError) -> AttributeNodeID {
    guard let attribute = attributeNode(qualifiedName, of: element) else { throw .notFound }
    try removeAttributeNode(attribute, from: element)
    return attribute
  }

  /// Removes the attribute of `element` with this namespace and local name and
  /// returns it, as `NamedNodeMap.removeNamedItemNS()` does.
  ///
  /// Throws `notFound` when there is none.
  ///
  /// https://dom.spec.whatwg.org/#dom-namednodemap-removenameditemns
  @discardableResult
  public mutating func removeAttributeNode(
    localName: String,
    namespace: String?,
    from element: NodeID
  ) throws(DOMError) -> AttributeNodeID {
    let attribute = attributeNode(localName: localName, namespace: namespace, of: element)
    guard let attribute else { throw .notFound }
    try removeAttributeNode(attribute, from: element)
    return attribute
  }
}
