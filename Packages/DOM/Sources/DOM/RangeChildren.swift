/// The children of a range's common ancestor that cloning and extracting its
/// contents work on: the first and last that are partially contained in it,
/// when its start and end are not one in the other, and those contained in it,
/// in tree order.
///
/// https://dom.spec.whatwg.org/#concept-range-clone
struct RangeChildren {
  var firstPartiallyContained: NodeID?
  var contained: [NodeID]
  var lastPartiallyContained: NodeID?
}

extension DOMTree {
  /// Steps 5 to 11 of "clone the contents" and "extract", which both share.
  ///
  /// https://dom.spec.whatwg.org/#concept-range-clone
  func children(of range: StaticRange) -> RangeChildren {
    let startNode = range.start.node
    let endNode = range.end.node
    var commonAncestor = startNode
    while !isInclusiveAncestor(commonAncestor, of: endNode), let next = parent(of: commonAncestor) {
      commonAncestor = next
    }
    let children = children(of: commonAncestor)
    let partiallyContained = children.filter { isPartiallyContained($0, in: range) }
    return RangeChildren(
      firstPartiallyContained: isInclusiveAncestor(startNode, of: endNode)
        ? nil : partiallyContained.first,
      contained: children.filter { isContained($0, in: range) },
      lastPartiallyContained: isInclusiveAncestor(endNode, of: startNode)
        ? nil : partiallyContained.last)
  }

  /// Whether `node` is an inclusive ancestor of one of `range`'s ends but not
  /// of the other.
  ///
  /// https://dom.spec.whatwg.org/#partially-contained
  func isPartiallyContained(_ node: NodeID, in range: StaticRange) -> Bool {
    isInclusiveAncestor(node, of: range.start.node) != isInclusiveAncestor(node, of: range.end.node)
  }
}
