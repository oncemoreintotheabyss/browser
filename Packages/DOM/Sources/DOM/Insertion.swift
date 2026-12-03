extension DOMTree {
  /// Inserts `node` into `parent` just before `child`, or at the end when
  /// `child` is nil, as `Node.insertBefore()` does. A node that already has a
  /// parent is moved; a document fragment is emptied and its children inserted
  /// in its place. Nodes from another document are adopted.
  ///
  /// Throws `hierarchyRequest` when the result would not be a valid tree, and
  /// `notFound` when `child` is not a child of `parent`.
  ///
  /// https://dom.spec.whatwg.org/#concept-node-pre-insert
  @discardableResult
  public mutating func insert(
    _ node: NodeID,
    into parent: NodeID,
    before child: NodeID?
  ) throws(DOMError) -> NodeID {
    try ensurePreInsertValidity(of: node, into: parent, before: child)
    let referenceChild = child == node ? nextSibling(of: node) : child
    insertUnchecked(node, into: parent, before: referenceChild)
    return node
  }

  /// Makes `node` the last child of `parent`, as `Node.appendChild()` does.
  /// See ``insert(_:into:before:)``.
  ///
  /// https://dom.spec.whatwg.org/#concept-node-append
  @discardableResult
  public mutating func append(_ node: NodeID, to parent: NodeID) throws(DOMError) -> NodeID {
    try insert(node, into: parent, before: nil)
  }

  /// Inserts `node` into `parent` before `child` without checking that the
  /// result is a valid tree.
  ///
  /// https://dom.spec.whatwg.org/#concept-node-insert
  mutating func insertUnchecked(_ node: NodeID, into parent: NodeID, before child: NodeID?) {
    let document = nodeDocument(of: parent)
    guard kind(of: node) == .documentFragment else {
      adoptUnchecked(node, into: document)
      link(node, into: parent, before: child)
      return
    }
    for fragmentChild in children(of: node) {
      adoptUnchecked(fragmentChild, into: document)
      link(fragmentChild, into: parent, before: child)
    }
  }
}
