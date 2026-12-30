/// `ellipse()`.
///
/// [CSS Shapes 1, section 3.1](https://drafts.csswg.org/css-shapes-1/#funcdef-basic-shape-ellipse)
///
/// In JSON: its members by name, the position left out when the function
/// leaves it out.
public struct EllipseShape: Sendable, Hashable, Codable {
  /// A percentage is of the reference box's width.
  public var horizontalRadius: ShapeRadius

  /// A percentage is of the reference box's height.
  public var verticalRadius: ShapeRadius

  /// The center, or nil when it was left out: that is the center of the
  /// reference box, but `offset-path` takes `offset-position` instead.
  public var position: BackgroundPosition?

  public init(
    horizontalRadius: ShapeRadius = .extent(.closestSide),
    verticalRadius: ShapeRadius = .extent(.closestSide),
    position: BackgroundPosition? = nil
  ) {
    self.horizontalRadius = horizontalRadius
    self.verticalRadius = verticalRadius
    self.position = position
  }
}
