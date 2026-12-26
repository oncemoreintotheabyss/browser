extension DOMTree {
  /// A new document fragment holding copies of what `range` holds, as
  /// `Range.cloneContents()` gives: the parts of the character data at its
  /// ends, copies of the elements partially in it holding their parts, and
  /// deep copies of the children wholly in it. The tree is not changed.
  ///
  /// Throws `hierarchyRequest` when a doctype is in the range, and
  /// `indexSize` when the range is not valid.
  ///
  /// https://dom.spec.whatwg.org/#concept-range-clone
  public mutating func cloneContents(of range: StaticRange) throws(DOMError) -> NodeID {
    guard isValid(range) else { throw .indexSize }
    let fragment = createDocumentFragment(in: range.start.node)
    if range.isCollapsed { return fragment }
    let start = range.start
    let end = range.end
    if start.node == end.node, data(of: start.node) != nil {
      try appendCopy(of: start.node, from: start.offset, to: end.offset, into: fragment)
      return fragment
    }
    let children = children(of: range)
    try ensureNoDoctype(in: children.contained)
    if let first = children.firstPartiallyContained {
      let inside = BoundaryPoint(node: first, offset: length(of: first))
      try cloneEnd(first, of: StaticRange(start: start, end: inside), into: fragment)
    }
    for child in children.contained {
      try append(clone(child, subtree: true), to: fragment)
    }
    if let last = children.lastPartiallyContained {
      let inside = BoundaryPoint(node: last, offset: 0)
      try cloneEnd(last, of: StaticRange(start: inside, end: end), into: fragment)
    }
    return fragment
  }

  /// Copies the partially contained `child` at one end of a range into
  /// `fragment`, given `subrange`, the part of the range inside it: when
  /// `child` holds character data it is that end's node, and its part in
  /// `subrange` is copied; otherwise a copy of `child` holds the contents of
  /// `subrange`.
  private mutating func cloneEnd(
    _ child: NodeID, of subrange: StaticRange, into fragment: NodeID
  ) throws(DOMError) {
    if data(of: child) != nil {
      try appendCopy(
        of: child, from: subrange.start.offset, to: subrange.end.offset, into: fragment)
      return
    }
    let copy = try append(clone(child), to: fragment)
    try append(cloneContents(of: subrange), to: copy)
  }

  /// Appends to `fragment` a copy of the character data `node` holding only
  /// its code units from `lower` to `upper`.
  mutating func appendCopy(
    of node: NodeID, from lower: Int, to upper: Int, into fragment: NodeID
  ) throws(DOMError) {
    let part = try substringData(of: node, offset: lower, count: upper - lower) ?? ""
    let copy = clone(node)
    setData(part, of: copy)
    try append(copy, to: fragment)
  }

  /// Throws `hierarchyRequest` when one of `children` is a doctype, which a
  /// document fragment cannot hold.
  func ensureNoDoctype(in children: [NodeID]) throws(DOMError) {
    if children.contains(where: { kind(of: $0) == .documentType }) { throw .hierarchyRequest }
  }
}
