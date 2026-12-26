extension DOMTree {
  /// Removes what `range` holds from the tree, as `Range.deleteContents()`
  /// does: the parts of the character data at its ends are cut, and the
  /// nodes wholly in it are removed. `range` is then collapsed where its
  /// contents were.
  ///
  /// Throws `indexSize` when the range is not valid.
  ///
  /// https://dom.spec.whatwg.org/#dom-range-deletecontents
  public mutating func deleteContents(of range: inout StaticRange) throws(DOMError) {
    guard isValid(range) else { throw .indexSize }
    if range.isCollapsed { return }
    let start = range.start
    let end = range.end
    if start.node == end.node, data(of: start.node) != nil {
      try replaceData(
        of: start.node, offset: start.offset, count: end.offset - start.offset, with: "")
      // A live range is collapsed by replacing its data.
      range = StaticRange(collapsedAt: start)
      return
    }
    let removed = outermostContainedNodes(in: range)
    let collapsed = pointAfterRemoving(range)
    if data(of: start.node) != nil {
      try replaceData(
        of: start.node, offset: start.offset, count: length(of: start.node) - start.offset,
        with: "")
    }
    for node in removed {
      remove(node)
    }
    if data(of: end.node) != nil {
      try replaceData(of: end.node, offset: 0, count: end.offset, with: "")
    }
    range = StaticRange(collapsedAt: collapsed)
  }

  /// The nodes contained in `range` whose parents are not, in tree order.
  ///
  /// https://dom.spec.whatwg.org/#dom-range-deletecontents
  private func outermostContainedNodes(in range: StaticRange) -> [NodeID] {
    var found: [NodeID] = []
    var next = following(range.start.node)
    while let node = next, node != range.end.node,
      position(of: BoundaryPoint(node: node, offset: 0), relativeTo: range.end) == .before
    {
      if isContained(node, in: range) {
        found.append(node)
        next = followingSkippingDescendants(node)
      } else {
        next = following(node)
      }
    }
    return found
  }
}
