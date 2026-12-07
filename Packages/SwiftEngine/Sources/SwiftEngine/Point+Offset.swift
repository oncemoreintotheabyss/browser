import DisplayList

extension Point {
  /// This point moved by `other`: a child's origin made absolute from its
  /// parent's.
  func offset(by other: Point) -> Point {
    Point(x: x + other.x, y: y + other.y)
  }
}
