/// Whether two nodes are the same, and whether they are equal: of the same
/// kind with the same data, and with equal children in the same order.
extension DOMTree {
  /// Whether `node` and `other` are equal, as `Node.isEqualNode()` decides.
  /// Walks both subtrees together, in tree order, without recursion.
  ///
  /// https://dom.spec.whatwg.org/#concept-node-equals
  public func isEqualNode(_ node: NodeID, to other: NodeID) -> Bool {
    var left: NodeID? = node
    var right: NodeID? = other
    // With the same number of children at every step of a walk in tree order,
    // the two walks visit nodes in the same places.
    while let leftNode = left, let rightNode = right {
      guard hasEqualData(leftNode, rightNode),
        childCount(of: leftNode) == childCount(of: rightNode)
      else { return false }
      left = following(leftNode, within: node)
      right = following(rightNode, within: other)
    }
    return left == nil && right == nil
  }

  /// Whether `attribute` and `other` are equal, as `Node.isEqualNode()`
  /// decides for two `Attr` nodes: the same namespace, local name, and value.
  ///
  /// https://dom.spec.whatwg.org/#concept-node-equals
  public func isEqualNode(_ attribute: AttributeNodeID, to other: AttributeNodeID) -> Bool {
    let left = self.attribute(of: attribute)
    let right = self.attribute(of: other)
    return left.namespace == right.namespace && left.localName == right.localName
      && left.value == right.value
  }

  /// Whether `node` and `other` are the same node, as `Node.isSameNode()`
  /// decides.
  ///
  /// https://dom.spec.whatwg.org/#dom-node-issamenode
  public func isSameNode(_ node: NodeID, as other: NodeID?) -> Bool {
    node == other
  }

  /// Whether `left` and `right` are of the same kind with the same data,
  /// leaving their children aside.
  private func hasEqualData(_ left: NodeID, _ right: NodeID) -> Bool {
    let kind = kind(of: left)
    guard kind == self.kind(of: right) else { return false }
    switch kind {
    case .document, .documentFragment:
      return true
    case .documentType:
      return name(of: left) == name(of: right) && publicID(of: left) == publicID(of: right)
        && systemID(of: left) == systemID(of: right)
    case .element:
      return hasEqualElementData(left, right)
    case .processingInstruction:
      return target(of: left) == target(of: right) && data(of: left) == data(of: right)
    case .cdataSection, .comment, .text:
      return data(of: left) == data(of: right)
    }
  }

  /// Whether two elements have the same namespace, prefix, local name, and
  /// attributes, in any order.
  private func hasEqualElementData(_ left: NodeID, _ right: NodeID) -> Bool {
    guard let leftPayload = elementPayload(of: left),
      let rightPayload = elementPayload(of: right)
    else { return false }
    let leftRecord = elements[leftPayload]
    let rightRecord = elements[rightPayload]
    guard leftRecord.namespace == rightRecord.namespace,
      leftRecord.prefix == rightRecord.prefix,
      leftRecord.localName == rightRecord.localName,
      leftRecord.attributeCount == rightRecord.attributeCount
    else { return false }
    let rightAttributes = attributeSlots(ofElementAt: rightPayload)
    return attributeSlots(ofElementAt: leftPayload).allSatisfy { attribute in
      rightAttributes.contains {
        $0.namespace == attribute.namespace && $0.localName == attribute.localName
          && $0.value == attribute.value
      }
    }
  }

  /// How many children `node` has.
  private func childCount(of node: NodeID) -> Int {
    var count = 0
    var child = firstChild(of: node)
    while let current = child {
      count += 1
      child = nextSibling(of: current)
    }
    return count
  }
}
