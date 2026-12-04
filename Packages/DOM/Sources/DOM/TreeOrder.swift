/// Walking the tree in tree order: a node comes before its children, and its
/// children come before its next sibling.
///
/// https://dom.spec.whatwg.org/#concept-tree-order
extension DOMTree {
  /// The node after `node` in tree order, or nil when there is none.
  ///
  /// With `root`, the walk stays among the inclusive descendants of `root`: it
  /// returns nil instead of leaving them. Start from `root` itself to visit its
  /// descendants. This allocates nothing, and it is safe to change the tree
  /// between calls as long as `node` is still inside `root`.
  ///
  /// ```swift
  /// var next = tree.following(root, within: root)
  /// while let node = next {
  ///   // ...
  ///   next = tree.following(node, within: root)
  /// }
  /// ```
  @inlinable
  public func following(_ node: NodeID, within root: NodeID? = nil) -> NodeID? {
    NodeID(link: followingLink(node.row, within: root?.row ?? NodeID.noRow))
  }

  /// The node after `node` and all of its descendants in tree order: its next
  /// sibling, or the next sibling of its nearest ancestor that has one. Use it
  /// to skip a subtree during a walk. See ``following(_:within:)``.
  @inlinable
  public func followingSkippingDescendants(
    _ node: NodeID,
    within root: NodeID? = nil
  ) -> NodeID? {
    let rootLink = root?.row ?? NodeID.noRow
    var current = node.row
    while current != rootLink, current != NodeID.noRow {
      let sibling = rows[Int(current)].nextSibling
      if sibling != NodeID.noRow { return NodeID(row: sibling) }
      current = rows[Int(current)].parent
    }
    return nil
  }

  /// The descendants of `node`, in tree order, as they are right now.
  ///
  /// https://dom.spec.whatwg.org/#concept-tree-descendant
  public func descendants(of node: NodeID) -> [NodeID] {
    var descendants: [NodeID] = []
    var link = followingLink(node.row, within: node.row)
    while link != NodeID.noRow {
      descendants.append(NodeID(row: link))
      link = followingLink(link, within: node.row)
    }
    return descendants
  }

  /// The ancestors of `node`, nearest first: its parent, then its parent's
  /// parent, up to its root.
  ///
  /// https://dom.spec.whatwg.org/#concept-tree-ancestor
  public func ancestors(of node: NodeID) -> [NodeID] {
    var ancestors: [NodeID] = []
    var link = rows[Int(node.row)].parent
    while link != NodeID.noRow {
      ancestors.append(NodeID(row: link))
      link = rows[Int(link)].parent
    }
    return ancestors
  }

  /// The root of `node`: the ancestor that has no parent, or `node` itself when
  /// it has no parent.
  ///
  /// https://dom.spec.whatwg.org/#concept-tree-root
  @inlinable
  public func root(of node: NodeID) -> NodeID {
    var link = node.row
    while rows[Int(link)].parent != NodeID.noRow {
      link = rows[Int(link)].parent
    }
    return NodeID(row: link)
  }

  /// Whether `node` is connected: its root is a document.
  ///
  /// https://dom.spec.whatwg.org/#connected
  public func isConnected(_ node: NodeID) -> Bool {
    kind(of: root(of: node)) == .document
  }

  /// Whether `other` is `node` or one of its descendants, as `Node.contains()`
  /// reports it.
  ///
  /// https://dom.spec.whatwg.org/#dom-node-contains
  @inlinable
  public func contains(_ other: NodeID, within node: NodeID) -> Bool {
    var link = other.row
    while link != NodeID.noRow {
      if link == node.row { return true }
      link = rows[Int(link)].parent
    }
    return false
  }
}
