/// A color gradient: colors at offsets along a line, out from a center, or
/// around one.
///
/// Before the first stop the first color continues, and after the last
/// stop the last color does. Repeating gradients, and CSS's other rules
/// about stop positions, are the producer's: the stops here are final.
public enum Gradient: Sendable, Hashable, Codable {
  /// Colors along the line from `start` (offset 0) to `end` (offset 1);
  /// each line across it, perpendicular, is one color.
  case linear(start: Point, end: Point, stops: [GradientStop])

  /// Colors on ellipses around `center`, from the center (offset 0) out to
  /// the ellipse with horizontal and vertical radii `radii` (offset 1).
  case radial(center: Point, radii: Size, stops: [GradientStop])

  /// Colors around `center`, by angle: offset 0 at `startAngle` degrees
  /// and offset 1 a whole turn later. Angles are CSS's: 0 points up and
  /// they grow clockwise.
  case conic(center: Point, startAngle: Double, stops: [GradientStop])
}
