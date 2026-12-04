/// Which `Attr` nodes belong to which element. An element's `Attr` nodes are
/// listed in `attributeNodesByElement` only while they are attached, and only
/// once one has been asked for, so an element nobody asked about costs nothing
/// here, and the common attribute paths test one empty dictionary at most.
extension DOMTree {
  /// The `Attr` node for the attribute at `index` of `element`, made now if
  /// nobody has asked for it before.
  mutating func attributeNode(forSlot index: Int, of element: NodeID, payload: Int)
    -> AttributeNodeID
  {
    let attribute = attributeSlot(index, ofElementAt: payload)
    if let existing = attachedAttributeNode(
      localName: attribute.localName,
      namespace: attribute.namespace,
      of: element
    ) {
      return existing
    }
    let node = addAttributeNode(attribute, document: nodeDocument(of: element))
    attach(node, to: element)
    return node
  }

  /// Makes `element` the owner of `attribute`, which has none. Its attribute
  /// must already be in the element's list.
  mutating func attach(_ attribute: AttributeNodeID, to element: NodeID) {
    attributeNodes[Int(attribute.index)].ownerElement = element
    attributeNodesByElement[element, default: []].append(attribute)
  }

  /// Takes `attribute` from its element, leaving it `value`: what its
  /// element's list held for it.
  mutating func detach(_ attribute: AttributeNodeID, keeping value: Attribute) {
    let record = attributeNodes[Int(attribute.index)]
    guard let owner = record.ownerElement else { return }
    attributeNodes[Int(attribute.index)] = AttributeNodeRecord(
      ownerElement: nil,
      document: nodeDocument(of: owner),
      attribute: value
    )
    var attached = attributeNodesByElement[owner] ?? []
    attached.removeAll { $0 == attribute }
    attributeNodesByElement[owner] = attached.isEmpty ? nil : attached
  }

  /// Detaches the `Attr` node, if there is one, for `attribute`, which was
  /// just removed from `element`.
  mutating func detachAttributeNode(for attribute: Attribute, removedFrom element: NodeID) {
    guard !attributeNodesByElement.isEmpty,
      let node = attachedAttributeNode(
        localName: attribute.localName,
        namespace: attribute.namespace,
        of: element
      )
    else { return }
    detach(node, keeping: attribute)
  }

  /// Detaches every `Attr` node of `element`: for freeing the element.
  mutating func detachAttributeNodes(of element: NodeID) {
    guard !attributeNodesByElement.isEmpty,
      let attached = attributeNodesByElement[element]
    else { return }
    for node in attached {
      detach(node, keeping: attribute(of: node))
    }
  }

  /// The attached `Attr` node of `element` with this namespace and local name.
  private func attachedAttributeNode(
    localName: String,
    namespace: String?,
    of element: NodeID
  ) -> AttributeNodeID? {
    attributeNodesByElement[element]?.first {
      let attribute = attributeNodes[Int($0.index)].attribute
      return attribute.localName == localName && attribute.namespace == namespace
    }
  }
}
