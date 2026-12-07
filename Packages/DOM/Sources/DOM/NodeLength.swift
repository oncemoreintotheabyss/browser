/// A node's index among its siblings and its length: what offsets into it
/// count.
extension DOMTree {
  /// The number of preceding siblings of `node`, or 0 when it has no parent.
  ///
  /// https://dom.spec.whatwg.org/#concept-tree-index
  public func index(of node: NodeID) -> Int {
    var index = 0
    var sibling = previousSibling(of: node)
    while let current = sibling {
      index += 1
      sibling = previousSibling(of: current)
    }
    return index
  }

  /// The length of `node`: 0 for a doctype, the length of the data in UTF-16
  /// code units for a node with character data, else the number of its
  /// children.
  ///
  /// https://dom.spec.whatwg.org/#concept-node-length
  public func length(of node: NodeID) -> Int {
    if kind(of: node) == .documentType { return 0 }
    if let length = dataLength(of: node) { return length }
    return children(of: node).count
  }
}
