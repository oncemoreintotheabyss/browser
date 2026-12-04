/// A place in the tree: a node and an offset into it. For a node with
/// character data the offset counts UTF-16 code units of its data; for any
/// other node it counts children, so 0 is before the first child.
///
/// https://dom.spec.whatwg.org/#concept-range-bp
public struct BoundaryPoint: Sendable, Hashable {
  public var node: NodeID
  public var offset: Int

  public init(node: NodeID, offset: Int) {
    self.node = node
    self.offset = offset
  }
}

/// Where one boundary point is relative to another.
///
/// https://dom.spec.whatwg.org/#concept-range-bp-position
public enum BoundaryPointPosition: Sendable, Hashable {
  case before
  case equal
  case after
}
