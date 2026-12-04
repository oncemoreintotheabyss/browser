/// Names one node of a ``StyledTree``.
///
/// Identifiers are handed out in the order nodes are added, starting at 0,
/// and a tree read from JSON adds its nodes in document order. So in a
/// fixture, node 0 is the root, node 1 its first child, node 2 that child's
/// first child (or, if it has none, the root's second child), and so on.
/// Layout's output names the styled node each fragment came from this way.
///
/// In JSON it is a bare number.
public struct StyledNodeID: Sendable, Hashable, Codable, Comparable {
  /// The node's position in the order nodes were added to the tree.
  public var index: Int

  /// Creates the identifier of the node added at `index`.
  public init(index: Int) {
    self.index = index
  }

  /// Reads a bare number.
  public init(from decoder: any Decoder) throws {
    index = try decoder.singleValueContainer().decode(Int.self)
  }

  /// Writes a bare number.
  public func encode(to encoder: any Encoder) throws {
    var container = encoder.singleValueContainer()
    try container.encode(index)
  }

  public static func < (lhs: Self, rhs: Self) -> Bool {
    lhs.index < rhs.index
  }
}
