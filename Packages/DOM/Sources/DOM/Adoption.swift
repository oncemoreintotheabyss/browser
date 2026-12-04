extension DOMTree {
  /// Moves `node` and its descendants into `document`, as
  /// `Document.adoptNode()` does: `node` is removed from its parent, and the
  /// node document of it and every descendant becomes `document`.
  ///
  /// Throws `notSupported` when `node` is a document.
  ///
  /// https://dom.spec.whatwg.org/#dom-document-adoptnode
  @discardableResult
  public mutating func adopt(_ node: NodeID, into document: NodeID) throws(DOMError) -> NodeID {
    guard kind(of: node) != .document else { throw .notSupported }
    adoptUnchecked(node, into: document)
    return node
  }

  /// https://dom.spec.whatwg.org/#concept-node-adopt
  mutating func adoptUnchecked(_ node: NodeID, into document: NodeID) {
    unlink(node)
    guard rows[Int(node.row)].document != document.row else { return }
    var link = node.row
    while link != NodeID.noRow {
      rows[Int(link)].document = document.row
      link = followingLink(link, within: node.row)
    }
  }

  /// The row after `link` in tree order among the inclusive descendants of
  /// `root`, or `NodeID.noRow` when `link` is the last of them.
  ///
  /// https://dom.spec.whatwg.org/#concept-tree-order
  @inlinable
  func followingLink(_ link: UInt32, within root: UInt32) -> UInt32 {
    let child = rows[Int(link)].firstChild
    if child != NodeID.noRow { return child }
    var current = link
    while current != root {
      let sibling = rows[Int(current)].nextSibling
      if sibling != NodeID.noRow { return sibling }
      current = rows[Int(current)].parent
      if current == NodeID.noRow { break }
    }
    return NodeID.noRow
  }
}
