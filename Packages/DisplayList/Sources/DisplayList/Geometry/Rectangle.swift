/// An axis-aligned rectangle in CSS pixels: the position of its top-left
/// corner and its size.
///
/// Producers emit rectangles with a width and height of zero or more.
/// Consumers treat a rectangle with a negative or zero extent as empty.
public struct Rectangle: Sendable, Hashable, Codable {
  /// The top-left corner.
  public var origin: Point

  /// The extent to the right of and below ``origin``.
  public var size: Size

  /// Creates a rectangle from its top-left corner and its size.
  public init(origin: Point, size: Size) {
    self.origin = origin
    self.size = size
  }

  /// Creates a rectangle from the coordinates of its top-left corner and
  /// its extents.
  public init(left: Double, top: Double, width: Double, height: Double) {
    self.origin = Point(x: left, y: top)
    self.size = Size(width: width, height: height)
  }
}
