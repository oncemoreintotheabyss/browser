extension DOMTree {
  /// Moves what `range` holds into `newParent` and puts `newParent` where it
  /// was, as `Range.surroundContents()` does; `newParent`'s children are
  /// removed first. `range` then holds `newParent`.
  ///
  /// Throws `invalidState` when a node other than text is partially in the
  /// range, `invalidNodeType` when `newParent` is a document, doctype, or
  /// document fragment, and what extracting and inserting throw.
  ///
  /// https://dom.spec.whatwg.org/#dom-range-surroundcontents
  public mutating func surroundContents(
    of range: inout StaticRange, with newParent: NodeID
  ) throws(DOMError) {
    guard isValid(range) else { throw .indexSize }
    if partiallyContainsNonText(range) { throw .invalidState }
    switch kind(of: newParent) {
    case .document, .documentFragment, .documentType: throw .invalidNodeType
    default: break
    }
    let fragment = try extractContents(of: &range)
    if hasChildren(newParent) { replaceAllUnchecked(with: nil, within: newParent) }
    try insert(newParent, into: &range)
    try append(fragment, to: newParent)
    try select(newParent, in: &range)
  }

  /// Whether a node that is not a `Text` node (a text node or a CDATA
  /// section) is partially contained in `range`: an inclusive ancestor of one
  /// end but not the other.
  private func partiallyContainsNonText(_ range: StaticRange) -> Bool {
    let ends = [range.start.node, range.end.node]
    return ends.contains { end in
      ([end] + ancestors(of: end)).contains { node in
        let isText = kind(of: node) == .text || kind(of: node) == .cdataSection
        return !isText && isPartiallyContained(node, in: range)
      }
    }
  }

  /// Sets `range` to hold `node` and nothing else.
  ///
  /// Throws `invalidNodeType` when `node` has no parent.
  ///
  /// https://dom.spec.whatwg.org/#concept-range-select
  private func select(_ node: NodeID, in range: inout StaticRange) throws(DOMError) {
    guard let parent = parent(of: node) else { throw .invalidNodeType }
    let index = index(of: node)
    range = StaticRange(
      start: BoundaryPoint(node: parent, offset: index),
      end: BoundaryPoint(node: parent, offset: index + 1))
  }
}
