/// One argument of the `ParentNode` and `ChildNode` methods that take a list:
/// a node, or a string that becomes a new text node.
///
/// https://dom.spec.whatwg.org/#converting-nodes-into-a-node
public enum NodeOrString: Hashable, Sendable {
  case node(NodeID)
  case string(String)
}

extension DOMTree {
  /// The single node `nodes` becomes, as the standard's "convert nodes into a
  /// node" makes it: each string becomes a text node in `document`, and more
  /// than one item go into a new document fragment, in order. Nil for an
  /// empty list.
  ///
  /// Throws `hierarchyRequest` when an item cannot go into a fragment.
  ///
  /// https://dom.spec.whatwg.org/#converting-nodes-into-a-node
  mutating func convertToNode(
    _ nodes: [NodeOrString],
    in document: NodeID
  ) throws(DOMError) -> NodeID? {
    var converted: [NodeID] = []
    for item in nodes {
      switch item {
      case .node(let node): converted.append(node)
      case .string(let data): converted.append(createTextNode(data, in: document))
      }
    }
    guard converted.count > 1 else { return converted.first }
    let fragment = createDocumentFragment(in: document)
    for node in converted {
      try append(node, to: fragment)
    }
    return fragment
  }

  /// The nodes in `nodes`, leaving the strings out.
  func nodesListed(in nodes: [NodeOrString]) -> Set<NodeID> {
    var listed = Set<NodeID>()
    for item in nodes {
      if case .node(let node) = item { listed.insert(node) }
    }
    return listed
  }
}
