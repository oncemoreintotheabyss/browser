/// The `ParentNode` and `ChildNode` methods that take a list of nodes and
/// strings. Each converts the list into one node (see ``NodeOrString``) and
/// then runs the ordinary insertion or replacement, with its checks and its
/// change records.
extension DOMTree {
  /// Inserts `nodes` before the first child of `parent`, as
  /// `ParentNode.prepend()` does.
  ///
  /// Throws `hierarchyRequest` when the result would not be a valid tree.
  ///
  /// https://dom.spec.whatwg.org/#dom-parentnode-prepend
  public mutating func prepend(_ nodes: [NodeOrString], to parent: NodeID) throws(DOMError) {
    guard let node = try convertToNode(nodes, in: parent) else { return }
    let first = firstChild(of: parent)
    try insert(node, into: parent, before: first)
  }

  /// Appends `nodes` to `parent`, as `ParentNode.append()` does.
  ///
  /// Throws `hierarchyRequest` when the result would not be a valid tree.
  ///
  /// https://dom.spec.whatwg.org/#dom-parentnode-append
  public mutating func append(_ nodes: [NodeOrString], to parent: NodeID) throws(DOMError) {
    guard let node = try convertToNode(nodes, in: parent) else { return }
    try insert(node, into: parent, before: nil)
  }

  /// Replaces every child of `parent` with `nodes`, as
  /// `ParentNode.replaceChildren()` does.
  ///
  /// Throws `hierarchyRequest` when the result would not be a valid tree.
  ///
  /// https://dom.spec.whatwg.org/#dom-parentnode-replacechildren
  public mutating func replaceChildren(
    of parent: NodeID,
    with nodes: [NodeOrString]
  ) throws(DOMError) {
    let node = try convertToNode(nodes, in: parent)
    try replaceChildren(of: parent, with: node)
  }

  /// Inserts `nodes` just before `child`, as `ChildNode.before()` does. Does
  /// nothing when `child` has no parent.
  ///
  /// Throws `hierarchyRequest` when the result would not be a valid tree.
  ///
  /// https://dom.spec.whatwg.org/#dom-childnode-before
  public mutating func insert(_ nodes: [NodeOrString], before child: NodeID) throws(DOMError) {
    guard let parent = parent(of: child) else { return }
    let listed = nodesListed(in: nodes)
    var viablePreviousSibling = previousSibling(of: child)
    while let sibling = viablePreviousSibling, listed.contains(sibling) {
      viablePreviousSibling = previousSibling(of: sibling)
    }
    guard let node = try convertToNode(nodes, in: child) else { return }
    let reference =
      if let viablePreviousSibling {
        nextSibling(of: viablePreviousSibling)
      } else {
        firstChild(of: parent)
      }
    try insert(node, into: parent, before: reference)
  }

  /// Inserts `nodes` just after `child`, as `ChildNode.after()` does. Does
  /// nothing when `child` has no parent.
  ///
  /// Throws `hierarchyRequest` when the result would not be a valid tree.
  ///
  /// https://dom.spec.whatwg.org/#dom-childnode-after
  public mutating func insert(_ nodes: [NodeOrString], after child: NodeID) throws(DOMError) {
    guard let parent = parent(of: child) else { return }
    let viableNextSibling = firstNextSibling(of: child, notIn: nodesListed(in: nodes))
    guard let node = try convertToNode(nodes, in: child) else { return }
    try insert(node, into: parent, before: viableNextSibling)
  }

  /// Puts `nodes` in the place of `child`, as `ChildNode.replaceWith()` does.
  /// Does nothing when `child` has no parent.
  ///
  /// Throws `hierarchyRequest` when the result would not be a valid tree.
  ///
  /// https://dom.spec.whatwg.org/#dom-childnode-replacewith
  public mutating func replace(_ child: NodeID, with nodes: [NodeOrString]) throws(DOMError) {
    guard let parent = parent(of: child) else { return }
    let viableNextSibling = firstNextSibling(of: child, notIn: nodesListed(in: nodes))
    let node = try convertToNode(nodes, in: child)
    // Converting may have moved `child` into the new fragment.
    if self.parent(of: child) == parent {
      if let node {
        try replaceChild(child, with: node, in: parent)
      } else {
        remove(child)
      }
    } else if let node {
      try insert(node, into: parent, before: viableNextSibling)
    }
  }

  /// The first sibling after `child` that is not in `listed`.
  private func firstNextSibling(of child: NodeID, notIn listed: Set<NodeID>) -> NodeID? {
    var sibling = nextSibling(of: child)
    while let current = sibling, listed.contains(current) {
      sibling = nextSibling(of: current)
    }
    return sibling
  }
}
