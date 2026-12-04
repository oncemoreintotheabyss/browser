extension DOMTree {
  /// Where `point` is relative to `other`, or nil when their nodes are not
  /// in the same tree (the standard requires them to be).
  ///
  /// https://dom.spec.whatwg.org/#concept-range-bp-position
  public func position(
    of point: BoundaryPoint,
    relativeTo other: BoundaryPoint
  ) -> BoundaryPointPosition? {
    // "Assert: nodeA and nodeB have the same root."
    guard root(of: point.node) == root(of: other.node) else { return nil }
    // "If nodeA is nodeB, then return equal if offsetA is offsetB, before
    // if offsetA is less than offsetB, and after if offsetA is greater than
    // offsetB."
    if point.node == other.node {
      if point.offset == other.offset { return .equal }
      return point.offset < other.offset ? .before : .after
    }
    // "If nodeA is following nodeB, then if the position of (nodeB, offsetB)
    // relative to (nodeA, offsetA) is before, return after, and if it is
    // after, return before."
    if compareDocumentPosition(of: other.node, with: point.node).contains(.following) {
      switch position(of: other, relativeTo: point) {
      case .before: return .after
      case .after: return .before
      case .equal, nil: return .equal
      }
    }
    // "If nodeA is an ancestor of nodeB: Let child be nodeB. While child is
    // not a child of nodeA, set child to its parent. If child's index is
    // less than offsetA, then return after."
    if contains(other.node, within: point.node) {
      var child = other.node
      while let parent = parent(of: child), parent != point.node {
        child = parent
      }
      if index(of: child) < point.offset { return .after }
    }
    // "Return before."
    return .before
  }

  /// Whether `point` comes before `other` in the tree.
  public func precedes(_ point: BoundaryPoint, _ other: BoundaryPoint) -> Bool {
    position(of: point, relativeTo: other) == .before
  }
}
