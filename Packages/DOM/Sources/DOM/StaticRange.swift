/// A range that does not follow changes to the tree: a start and an end
/// boundary point.
///
/// https://dom.spec.whatwg.org/#interface-staticrange
public struct StaticRange: Sendable, Hashable {
  public var start: BoundaryPoint
  public var end: BoundaryPoint

  public init(start: BoundaryPoint, end: BoundaryPoint) {
    self.start = start
    self.end = end
  }

  /// A range that starts and ends at `point`.
  public init(collapsedAt point: BoundaryPoint) {
    self.init(start: point, end: point)
  }

  /// Whether the range is empty: its start is its end.
  ///
  /// https://dom.spec.whatwg.org/#range-collapsed
  public var isCollapsed: Bool { start == end }
}

extension DOMTree {
  /// Whether `range` is valid: its offsets are between 0 and their nodes'
  /// lengths, its nodes are in the same tree, and its start is not after
  /// its end.
  ///
  /// https://dom.spec.whatwg.org/#staticrange-valid
  public func isValid(_ range: StaticRange) -> Bool {
    let offsetsFit = [range.start, range.end].allSatisfy { point in
      isValid(point.node) && 0 <= point.offset && point.offset <= length(of: point.node)
    }
    guard offsetsFit else { return false }
    return position(of: range.start, relativeTo: range.end).map { $0 != .after } ?? false
  }
}
