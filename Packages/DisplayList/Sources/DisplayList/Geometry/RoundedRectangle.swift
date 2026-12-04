/// A rectangle whose corners are quarter ellipses, as CSS `border-radius`
/// describes them.
///
/// Each corner is a ``Size``: `width` is the horizontal radius and `height`
/// the vertical radius. A corner with a zero radius in either direction is
/// square. Producers resolve percentages and scale overlapping radii down
/// (CSS Backgrounds and Borders, "Overlapping Curves") before emitting, so
/// the radii of two adjacent corners never add up to more than the side
/// they share.
public struct RoundedRectangle: Sendable, Hashable, Codable {
  /// The bounding rectangle.
  public var rectangle: Rectangle

  /// The radii of the top-left corner.
  public var topLeft: Size

  /// The radii of the top-right corner.
  public var topRight: Size

  /// The radii of the bottom-right corner.
  public var bottomRight: Size

  /// The radii of the bottom-left corner.
  public var bottomLeft: Size

  /// Creates a rounded rectangle from its bounds and each corner's radii,
  /// clockwise from the top-left.
  public init(
    rectangle: Rectangle,
    topLeft: Size,
    topRight: Size,
    bottomRight: Size,
    bottomLeft: Size
  ) {
    self.rectangle = rectangle
    self.topLeft = topLeft
    self.topRight = topRight
    self.bottomRight = bottomRight
    self.bottomLeft = bottomLeft
  }

  /// Creates a rounded rectangle whose four corners are circular arcs of
  /// the same radius. A radius of zero gives square corners.
  public init(rectangle: Rectangle, radius: Double = 0) {
    let corner = Size(width: radius, height: radius)
    self.init(
      rectangle: rectangle,
      topLeft: corner,
      topRight: corner,
      bottomRight: corner,
      bottomLeft: corner
    )
  }
}
