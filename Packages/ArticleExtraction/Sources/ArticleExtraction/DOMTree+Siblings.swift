import DOM

extension DOMTree {
  func nextElementSibling(of node: NodeID) -> NodeID? {
    var next = nextSibling(of: node)
    while let sibling = next, kind(of: sibling) != .element { next = nextSibling(of: sibling) }
    return next
  }

  func previousElementSibling(of node: NodeID) -> NodeID? {
    var previous = previousSibling(of: node)
    while let sibling = previous, kind(of: sibling) != .element {
      previous = previousSibling(of: sibling)
    }
    return previous
  }

  /// The siblings of `node` before it, nearest first.
  func precedingSiblings(of node: NodeID) -> [NodeID] {
    Array(sequence(first: node) { previousSibling(of: $0) }.dropFirst())
  }

  /// The siblings of `node` after it, in order.
  func followingSiblings(of node: NodeID) -> [NodeID] {
    Array(sequence(first: node) { nextSibling(of: $0) }.dropFirst())
  }
}
