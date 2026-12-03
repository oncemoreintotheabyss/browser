extension DOMTree {
  /// Replaces `child` with `node` within `parent`, as `Node.replaceChild()`
  /// does, and returns `child`. A document fragment is emptied and its
  /// children take the place of `child`.
  ///
  /// Throws `hierarchyRequest` when the result would not be a valid tree, and
  /// `notFound` when `child` is not a child of `parent`.
  ///
  /// https://dom.spec.whatwg.org/#concept-node-replace
  @discardableResult
  public mutating func replaceChild(
    _ child: NodeID,
    with node: NodeID,
    in parent: NodeID
  ) throws(DOMError) -> NodeID {
    try ensurePreInsertValidity(of: node, into: parent, before: child, excluding: .one(child))
    var referenceChild = nextSibling(of: child)
    if referenceChild == node { referenceChild = nextSibling(of: node) }
    adoptUnchecked(node, into: nodeDocument(of: parent))
    // After the adoption `child` only lacks a parent when it is `node` itself.
    unlink(child)
    insertUnchecked(node, into: parent, before: referenceChild)
    return child
  }

  /// Removes every child of `parent` and then, when `node` is not nil, appends
  /// it, as `ParentNode.replaceChildren()` does for a single node. The validity
  /// check runs first and looks past the children that are about to go.
  ///
  /// Throws `hierarchyRequest` when `node` could not be the only child of
  /// `parent`.
  ///
  /// https://dom.spec.whatwg.org/#dom-parentnode-replacechildren
  public mutating func replaceChildren(
    of parent: NodeID,
    with node: NodeID?
  ) throws(DOMError) {
    if let node {
      try ensurePreInsertValidity(of: node, into: parent, before: nil, excluding: .all)
    }
    replaceAllUnchecked(with: node, within: parent)
  }

  /// Replaces all children of `parent` with `node` without checking that the
  /// result is a valid tree.
  ///
  /// https://dom.spec.whatwg.org/#concept-node-replace-all
  mutating func replaceAllUnchecked(with node: NodeID?, within parent: NodeID) {
    for child in children(of: parent) {
      unlink(child)
    }
    if let node {
      insertUnchecked(node, into: parent, before: nil)
    }
  }
}
