/// Names one node of a ``DOMTree``.
///
/// A `NodeID` is a small value that is cheap to copy, compare, hash, and send
/// between threads. It keeps naming the same node, however the tree is
/// mutated, until that node is reclaimed (see ``DOMTree/reclaim(keeping:)``).
/// After that it names nothing: ``DOMTree/isValid(_:)`` is false for it, it is
/// not equal to any `NodeID` made later, and reading through it stops the
/// program instead of answering for whatever node took its place. It means
/// nothing to any other tree, and it carries no information about how nodes
/// are stored.
public struct NodeID: Hashable, Sendable {
  /// The row of the tree's storage that holds this node.
  @usableFromInline let row: UInt32

  /// Which use of the row this is. A row's generation goes up each time the
  /// node in it is reclaimed.
  @usableFromInline let generation: UInt16

  /// The link value that means "no node".
  @usableFromInline static let noRow = UInt32.max

  @inlinable
  init(row: UInt32, generation: UInt16) {
    self.row = row
    self.generation = generation
  }
}
