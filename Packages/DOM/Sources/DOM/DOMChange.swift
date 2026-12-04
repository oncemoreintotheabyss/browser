/// One mutation of a ``DOMTree``, as plain data: what the tree's change log
/// records while ``DOMTree/startRecordingChanges()`` is in effect.
///
/// There is one record per node: inserting a document fragment records each
/// child's removal from the fragment and its insertion, and moving a node
/// records its removal and then its insertion. Sibling links are the ones the
/// node had right after it was inserted, or right before it was removed.
///
/// These are what style, layout, and a document layer invalidate from, and
/// what the standard's mutation records will be built from (see the package's
/// `AGENT.md`).
public enum DOMChange: Hashable, Sendable {
  /// `node` became a child of `parent`, between the two siblings.
  case inserted(_ node: NodeID, parent: NodeID, previousSibling: NodeID?, nextSibling: NodeID?)

  /// `node` stopped being a child of `oldParent`, where it sat between the two
  /// siblings.
  case removed(
    _ node: NodeID,
    oldParent: NodeID,
    oldPreviousSibling: NodeID?,
    oldNextSibling: NodeID?
  )

  /// The attribute with this local name and namespace was added to `element`
  /// (`oldValue` is nil) or given a new value.
  case attributeSet(_ element: NodeID, localName: String, namespace: String?, oldValue: String?)

  /// The attribute with this local name and namespace was removed from
  /// `element`.
  case attributeRemoved(_ element: NodeID, localName: String, namespace: String?, oldValue: String)

  /// The data of the text, comment, CDATA section, or processing instruction
  /// `node` changed.
  case characterDataChanged(_ node: NodeID, oldValue: String)
}
