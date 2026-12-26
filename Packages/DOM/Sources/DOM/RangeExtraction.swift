extension DOMTree {
  /// Moves what `range` holds into a new document fragment, as
  /// `Range.extractContents()` does: the parts of the character data at its
  /// ends are copied and cut, the elements partially in it are copied holding
  /// their parts, and the children wholly in it are moved. `range` is then
  /// collapsed where its contents were.
  ///
  /// Throws `hierarchyRequest` when a doctype is in the range, and
  /// `indexSize` when the range is not valid.
  ///
  /// https://dom.spec.whatwg.org/#concept-range-extract
  public mutating func extractContents(of range: inout StaticRange) throws(DOMError) -> NodeID {
    guard isValid(range) else { throw .indexSize }
    let fragment = createDocumentFragment(in: range.start.node)
    if range.isCollapsed { return fragment }
    let start = range.start
    let end = range.end
    if start.node == end.node, data(of: start.node) != nil {
      try extractData(of: start.node, from: start.offset, to: end.offset, into: fragment)
      // A live range is collapsed by replacing its data.
      range = StaticRange(collapsedAt: start)
      return fragment
    }
    let children = children(of: range)
    try ensureNoDoctype(in: children.contained)
    let collapsed = pointAfterRemoving(range)
    if let first = children.firstPartiallyContained {
      let inside = BoundaryPoint(node: first, offset: length(of: first))
      try extractEnd(first, of: StaticRange(start: start, end: inside), into: fragment)
    }
    for child in children.contained {
      try append(child, to: fragment)
    }
    if let last = children.lastPartiallyContained {
      let inside = BoundaryPoint(node: last, offset: 0)
      try extractEnd(last, of: StaticRange(start: inside, end: end), into: fragment)
    }
    range = StaticRange(collapsedAt: collapsed)
    return fragment
  }

  /// Moves the part of the partially contained `child` at one end of a range
  /// into `fragment`, given `subrange`, the part of the range inside it: when
  /// `child` holds character data it is that end's node, and its part in
  /// `subrange` is copied and cut; otherwise a copy of `child` holds the
  /// extracted contents of `subrange`.
  private mutating func extractEnd(
    _ child: NodeID, of subrange: StaticRange, into fragment: NodeID
  ) throws(DOMError) {
    if data(of: child) != nil {
      try extractData(
        of: child, from: subrange.start.offset, to: subrange.end.offset, into: fragment)
      return
    }
    let copy = try append(clone(child), to: fragment)
    var inside = subrange
    try append(extractContents(of: &inside), to: copy)
  }

  /// Appends to `fragment` a copy of the character data `node` holding its
  /// code units from `lower` to `upper`, and cuts them from `node`.
  private mutating func extractData(
    of node: NodeID, from lower: Int, to upper: Int, into fragment: NodeID
  ) throws(DOMError) {
    try appendCopy(of: node, from: lower, to: upper, into: fragment)
    try replaceData(of: node, offset: lower, count: upper - lower, with: "")
  }

  /// Where a range is collapsed once its contents are extracted or deleted:
  /// its start when that holds its end, and otherwise just after the start's
  /// ancestor that is a child of the end's.
  ///
  /// https://dom.spec.whatwg.org/#concept-range-extract
  func pointAfterRemoving(_ range: StaticRange) -> BoundaryPoint {
    let start = range.start
    if isInclusiveAncestor(start.node, of: range.end.node) { return start }
    var reference = start.node
    while let parent = parent(of: reference), !isInclusiveAncestor(parent, of: range.end.node) {
      reference = parent
    }
    guard let parent = parent(of: reference) else { return start }
    return BoundaryPoint(node: parent, offset: index(of: reference) + 1)
  }
}
