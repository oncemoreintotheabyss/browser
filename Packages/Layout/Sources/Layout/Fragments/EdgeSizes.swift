/// Four widths in CSS pixels, one for each side of a box: its used margins,
/// its border widths, or its padding.
public struct EdgeSizes: Sendable, Hashable, Codable {
  /// No width on any side.
  public static let zero = Self(top: 0, right: 0, bottom: 0, left: 0)

  /// The width on the top side.
  public var top: Double

  /// The width on the right side.
  public var right: Double

  /// The width on the bottom side.
  public var bottom: Double

  /// The width on the left side.
  public var left: Double

  /// The left and right widths together.
  public var horizontal: Double { left + right }

  /// The top and bottom widths together.
  public var vertical: Double { top + bottom }

  /// Creates edge sizes in the order CSS shorthands use: top, right, bottom,
  /// left.
  public init(top: Double, right: Double, bottom: Double, left: Double) {
    self.top = top
    self.right = right
    self.bottom = bottom
    self.left = left
  }
}
