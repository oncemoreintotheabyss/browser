/// One node in a ``DOMTree``'s storage: its place in the tree, what it is, and
/// where to find the data only its kind has.
///
/// Links are row numbers, with `NodeID.noRow` for "none". Keep this small and
/// free of references: traversal reads rows and nothing else.
struct NodeRow: Sendable {
  var parent = NodeID.noRow
  var firstChild = NodeID.noRow
  var lastChild = NodeID.noRow
  var previousSibling = NodeID.noRow
  var nextSibling = NodeID.noRow
  /// The row of this node's node document. A document's is its own row.
  var document: UInt32
  /// An index into the side array for this node's kind.
  var payload: UInt32
  var kind: NodeKind
}
