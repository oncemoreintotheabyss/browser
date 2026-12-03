extension DOMTree {
  /// Removes `child` from `parent`, as `Node.removeChild()` does. The node and
  /// its descendants stay in the tree's storage and can be inserted again.
  ///
  /// Throws `notFound` when `child` is not a child of `parent`.
  ///
  /// https://dom.spec.whatwg.org/#concept-node-pre-remove
  @discardableResult
  public mutating func removeChild(
    _ child: NodeID,
    from parent: NodeID
  ) throws(DOMError) -> NodeID {
    guard self.parent(of: child) == parent else { throw .notFound }
    unlink(child)
    return child
  }

  /// Removes `node` from its parent, as `ChildNode.remove()` does. Does nothing
  /// when it has no parent.
  ///
  /// https://dom.spec.whatwg.org/#dom-childnode-remove
  public mutating func remove(_ node: NodeID) {
    unlink(node)
  }
}
