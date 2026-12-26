extension DOMTree {
  /// Inserts `node` at the start of `range`, as `Range.insertNode()` does: a
  /// text start is split there first. The insertion is checked before the
  /// split, so a refused node leaves the text whole. A collapsed range then
  /// ends after what was inserted.
  ///
  /// Throws `hierarchyRequest` when the start is in a comment or processing
  /// instruction, in a text node with no parent, or is `node` itself, or
  /// when the result would not be a valid tree.
  ///
  /// https://dom.spec.whatwg.org/#concept-range-insert
  public mutating func insert(_ node: NodeID, into range: inout StaticRange) throws(DOMError) {
    let start = range.start
    let startKind = kind(of: start.node)
    let isText = startKind == .text || startKind == .cdataSection
    if startKind == .processingInstruction || startKind == .comment
      || (isText && parent(of: start.node) == nil) || start.node == node
    {
      throw .hierarchyRequest
    }
    var reference = isText ? start.node : child(of: start.node, at: start.offset)
    let parent = try parentForInsertion(before: reference, at: start)
    try ensurePreInsertValidity(of: node, into: parent, before: reference)
    if isText { reference = try splitText(start.node, at: start.offset) }
    if reference == node { reference = nextSibling(of: node) }
    if self.parent(of: node) != nil { remove(node) }
    var newOffset = reference.map { index(of: $0) } ?? length(of: parent)
    newOffset += kind(of: node) == .documentFragment ? length(of: node) : 1
    try insert(node, into: parent, before: reference)
    if range.isCollapsed { range.end = BoundaryPoint(node: parent, offset: newOffset) }
  }

  /// The start's node when there is no `reference`, and its parent otherwise.
  private func parentForInsertion(
    before reference: NodeID?, at start: BoundaryPoint
  ) throws(DOMError) -> NodeID {
    guard let reference else { return start.node }
    guard let parent = parent(of: reference) else { throw .hierarchyRequest }
    return parent
  }

  /// The child of `node` at `index`, or nil when it has fewer children.
  private func child(of node: NodeID, at index: Int) -> NodeID? {
    var child = firstChild(of: node)
    for _ in 0..<max(index, 0) {
      guard let current = child else { return nil }
      child = nextSibling(of: current)
    }
    return child
  }
}
