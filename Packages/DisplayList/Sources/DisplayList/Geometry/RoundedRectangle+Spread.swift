extension RoundedRectangle {
  /// This rectangle with every edge moved out by `distance`, or in when it is
  /// negative: the shape of an outer box shadow with that spread, and the
  /// hole of an inner one with the opposite spread.
  ///
  /// [CSS Backgrounds 3, section 4.2](https://drafts.csswg.org/css-backgrounds-3/#corner-shaping):
  /// the radii grow by less than the distance where they are small, "so that a
  /// small rounded corner with a big outset does not appear to be
  /// disproportionally round", and a square corner stays square. Section 6.1.1
  /// says so of outer shadows only; `box-shadow-radius-001.html` in
  /// web-platform-tests holds inner ones to it too.
  public func spread(by distance: Double) -> Self {
    spread(top: distance, right: distance, bottom: distance, left: distance)
  }

  /// This rectangle with each edge moved out by its own distance, and its
  /// corners shaped as ``spread(by:)`` shapes them.
  public func spread(top: Double, right: Double, bottom: Double, left: Double) -> Self {
    let edge = rectangle.size
    func corner(_ radius: Size, horizontal: Double, vertical: Double) -> Size {
      let coverage =
        edge.width > 0 && edge.height > 0
        ? 2 * min(radius.width / edge.width, radius.height / edge.height) : 0
      return Size(
        width: Self.adjusted(radius.width, by: horizontal, coverage: coverage),
        height: Self.adjusted(radius.height, by: vertical, coverage: coverage))
    }
    return Self(
      rectangle: Rectangle(
        left: rectangle.origin.x - left,
        top: rectangle.origin.y - top,
        width: max(0, edge.width + left + right),
        height: max(0, edge.height + top + bottom)),
      topLeft: corner(topLeft, horizontal: left, vertical: top),
      topRight: corner(topRight, horizontal: right, vertical: top),
      bottomRight: corner(bottomRight, horizontal: right, vertical: bottom),
      bottomLeft: corner(bottomLeft, horizontal: left, vertical: bottom)
    )
  }

  /// "To compute the adjusted radius dimension given numbers coverage, radius,
  /// and outset: If radius is greater than outset, or if coverage is greater
  /// than 1, then return radius + outset. Let ratio be radius / outset. Return
  /// radius + outset * (1 - (1 - ratio)^3 * (1 - coverage^3))."
  private static func adjusted(_ radius: Double, by outset: Double, coverage: Double) -> Double {
    guard outset > 0 else { return max(0, radius + outset) }
    guard radius <= outset, coverage <= 1 else { return radius + outset }
    let sharpness = 1 - radius / outset
    let uncovered = 1 - coverage * coverage * coverage
    return radius + outset * (1 - sharpness * sharpness * sharpness * uncovered)
  }
}
