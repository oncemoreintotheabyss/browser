extension DOMTree {
  /// Moves `node` and its descendants into `document`, as
  /// `Document.adoptNode()` does: `node` is removed from its parent, and the
  /// node document of it and every descendant becomes `document`.
  ///
  /// Any node can be passed as `document`, and stands for its node document.
  ///
  /// Throws `notSupported` when `node` is a document.
  ///
  /// https://dom.spec.whatwg.org/#dom-document-adoptnode
  @discardableResult
  public mutating func adopt(_ node: NodeID, into document: NodeID) throws(DOMError) -> NodeID {
    guard kind(of: node) != .document else { throw .notSupported }
    adoptUnchecked(node, into: nodeDocument(of: document))
    return node
  }

  /// https://dom.spec.whatwg.org/#concept-node-adopt
  mutating func adoptUnchecked(_ node: NodeID, into document: NodeID) {
    unlink(node)
    guard rows[Int(node.row)].document != document.row else { return }
    var pending = setNodeDocument(of: node, to: document)
    while let (contents, document) = pending.popLast() {
      guard rows[Int(contents.row)].document != document.row else { continue }
      pending += setNodeDocument(of: contents, to: document)
    }
  }

  /// Sets the node document of `node` and its descendants, and returns the
  /// template contents among them with the document each must be adopted
  /// into: the template element's adopting steps. A list rather than a
  /// recursive call, because templates can nest deeper than the stack.
  ///
  /// https://html.spec.whatwg.org/multipage/scripting.html#template-adopting-steps
  private mutating func setNodeDocument(
    of node: NodeID,
    to document: NodeID
  ) -> [(NodeID, NodeID)] {
    var templateContents: [(NodeID, NodeID)] = []
    var link = node.row
    while link != NodeID.noRow {
      rows[Int(link)].document = document.row
      if rows[Int(link)].hasTemplateContents, let contents = templateContentsByTemplate[link] {
        let owner = appropriateTemplateContentsOwnerDocument(of: document)
        templateContents.append((NodeID(row: contents), owner))
      }
      link = followingLink(link, within: node.row)
    }
    return templateContents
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
