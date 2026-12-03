/// Where one node is relative to another, as `Node.compareDocumentPosition()`
/// reports it. The raw values are the standard's `DOCUMENT_POSITION_*`
/// constants.
///
/// https://dom.spec.whatwg.org/#dom-node-comparedocumentposition
public struct DocumentPosition: OptionSet, Hashable, Sendable {
  public let rawValue: UInt16

  public init(rawValue: UInt16) {
    self.rawValue = rawValue
  }

  /// The two nodes are not in the same tree.
  public static let disconnected = DocumentPosition(rawValue: 0x01)
  /// The other node comes before the node in tree order.
  public static let preceding = DocumentPosition(rawValue: 0x02)
  /// The other node comes after the node in tree order.
  public static let following = DocumentPosition(rawValue: 0x04)
  /// The other node is an ancestor of the node.
  public static let contains = DocumentPosition(rawValue: 0x08)
  /// The other node is a descendant of the node.
  public static let containedBy = DocumentPosition(rawValue: 0x10)
  /// The order reported has no meaning beyond being consistent.
  public static let implementationSpecific = DocumentPosition(rawValue: 0x20)
}

extension DOMTree {
  /// Where `other` is relative to `node`, as
  /// `node.compareDocumentPosition(other)` reports it. Empty when they are the
  /// same node.
  ///
  /// Nodes in different trees are ordered by when they were created, which
  /// meets the standard's one requirement: that the order is consistent.
  ///
  /// https://dom.spec.whatwg.org/#dom-node-comparedocumentposition
  public func compareDocumentPosition(of node: NodeID, with other: NodeID) -> DocumentPosition {
    if node == other { return [] }
    // Root first, so that the two paths agree up to the last common ancestor.
    let nodePath = Array(ancestors(of: node).reversed()) + [node]
    let otherPath = Array(ancestors(of: other).reversed()) + [other]
    guard nodePath[0] == otherPath[0] else {
      let order: DocumentPosition = other.row < node.row ? .preceding : .following
      return [.disconnected, .implementationSpecific, order]
    }
    var depth = 0
    while depth < nodePath.count, depth < otherPath.count, nodePath[depth] == otherPath[depth] {
      depth += 1
    }
    if depth == otherPath.count { return [.contains, .preceding] }
    if depth == nodePath.count { return [.containedBy, .following] }
    // The paths part ways at two children of the same parent. Whichever of the
    // two comes first puts its whole subtree first.
    var sibling = nextSibling(of: otherPath[depth])
    while let current = sibling {
      if current == nodePath[depth] { return .preceding }
      sibling = nextSibling(of: current)
    }
    return .following
  }
}
