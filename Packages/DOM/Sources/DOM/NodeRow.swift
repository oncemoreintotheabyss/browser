/// One node in a ``DOMTree``'s storage: its place in the tree, what it is, and
/// where to find the data only its kind has.
///
/// Links are row numbers, with `NodeID.noRow` for "none". Keep this small and
/// free of references: traversal reads rows and nothing else.
///
/// It is usable from inline code, not public: the reads that traversal is made
/// of are inlined into the packages that call them, and those need to see the
/// layout. Nothing outside this package can name it.
@usableFromInline
struct NodeRow: Sendable {
  @usableFromInline var parent = NodeID.noRow
  @usableFromInline var firstChild = NodeID.noRow
  @usableFromInline var lastChild = NodeID.noRow
  @usableFromInline var previousSibling = NodeID.noRow
  @usableFromInline var nextSibling = NodeID.noRow
  /// The row of this node's node document. A document's is its own row.
  @usableFromInline var document: UInt32
  /// An index into the side array for this node's kind.
  @usableFromInline var payload: UInt32
  @usableFromInline var kind: NodeKind
  /// Whether this node is an HTML `template`, which has template contents.
  /// It fits in the row's padding, and spares the hierarchy check a
  /// dictionary lookup on every insertion.
  @usableFromInline var hasTemplateContents = false
  /// Which use of this row the node in it is. Every `NodeID` of the node
  /// carries the same number, so one that outlived its node is caught. It
  /// fits in the row's padding too: the row is still 32 bytes.
  @usableFromInline var generation: UInt16 = 0
}
