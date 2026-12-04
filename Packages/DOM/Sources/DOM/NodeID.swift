/// Names one node of a ``DOMTree``.
///
/// A `NodeID` is a small value that is cheap to copy, compare, hash, and send
/// between threads. It stays valid, and keeps naming the same node, for as long
/// as the tree that made it exists, however the tree is mutated. It means
/// nothing to any other tree, and it carries no information about how nodes are
/// stored.
public struct NodeID: Hashable, Sendable {
  /// The row of the tree's storage that holds this node.
  @usableFromInline let row: UInt32

  /// The link value that means "no node".
  @usableFromInline static let noRow = UInt32.max

  @inlinable
  init(row: UInt32) {
    self.row = row
  }

  /// The node a stored link names, or nil when the link is empty.
  @inlinable
  init?(link: UInt32) {
    guard link != Self.noRow else { return nil }
    row = link
  }
}
