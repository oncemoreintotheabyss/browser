/// `circle()`.
///
/// [CSS Shapes 1, section 3.1](https://drafts.csswg.org/css-shapes-1/#funcdef-basic-shape-circle)
///
/// In JSON: `{ "radius": …, "position": [horizontal, vertical] }`, the
/// position left out when the function leaves it out.
public struct CircleShape: Sendable, Hashable, Codable {
  /// A percentage is of the reference box's direction-agnostic size.
  public var radius: ShapeRadius

  /// The center, or nil when it was left out: that is the center of the
  /// reference box, but `offset-path` takes `offset-position` instead.
  public var position: BackgroundPosition?

  public init(radius: ShapeRadius = .extent(.closestSide), position: BackgroundPosition? = nil) {
    self.radius = radius
    self.position = position
  }
}
