// `x` and `y` are the names every reader expects for coordinates.
// swiftlint:disable identifier_name

/// A position in CSS pixels. The origin is the top-left corner of the
/// surface being drawn, `x` grows to the right and `y` grows downward.
public struct Point: Sendable, Hashable, Codable {
  /// The point at the origin.
  public static let zero = Self(x: 0, y: 0)

  /// The distance from the left edge.
  public var x: Double

  /// The distance from the top edge.
  public var y: Double

  /// Creates a point from its two coordinates.
  public init(x: Double, y: Double) {
    self.x = x
    self.y = y
  }
}

// swiftlint:enable identifier_name
