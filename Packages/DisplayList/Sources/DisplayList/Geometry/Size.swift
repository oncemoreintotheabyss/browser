/// A width and a height in CSS pixels.
///
/// Also used for one corner of a ``RoundedRectangle``, where `width` is the
/// horizontal radius and `height` the vertical radius of the corner's ellipse.
public struct Size: Sendable, Hashable, Codable {
  /// The size with no extent.
  public static let zero = Self(width: 0, height: 0)

  /// The horizontal extent.
  public var width: Double

  /// The vertical extent.
  public var height: Double

  /// Creates a size from its two extents.
  public init(width: Double, height: Double) {
    self.width = width
    self.height = height
  }
}
