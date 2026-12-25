import StyleOutput

/// Computed gradients as CSS text, leaving out the parts at their defaults
/// (a linear gradient's `180deg`, a radial gradient's `ellipse
/// farthest-corner`, a conic gradient's `from 0deg`, and `at 50% 50%`), as
/// CSSOM's "shortest serialization" principle asks and browsers do.
///
/// https://drafts.csswg.org/cssom/#serializing-css-values
enum GradientSerialization {
  static func gradient(_ gradient: ImageGradient) -> String {
    switch gradient {
    case .conic(let conic):
      let stops = conic.stops.map { stop in
        ComputedValueSerialization.color(stop.color)
          + (stop.turns.map { " " + ComputedValueSerialization.number($0 * 360) + "deg" } ?? "")
      }
      let angle = ComputedValueSerialization.number(conic.from) + "deg"
      let from = conic.from == 0 ? nil : "from " + angle
      let parts = [from, at(conic.position)].compactMap(\.self).joined(separator: " ")
      return function("conic-gradient", conic.isRepeating, parts, stops.joined(separator: ", "))
    case .linear(let linear):
      return function(
        "linear-gradient", linear.isRepeating, direction(linear.direction) ?? "",
        colorStops(linear.stops))
    case .radial(let radial):
      let parts = [shapeAndSize(radial), at(radial.position)].compactMap(\.self)
      return function(
        "radial-gradient", radial.isRepeating, parts.joined(separator: " "),
        colorStops(radial.stops))
    }
  }

  /// `name(parts, stops)`, or `name(stops)` when no part is written.
  private static func function(
    _ name: String, _ isRepeating: Bool, _ parts: String, _ stops: String
  ) -> String {
    let arguments = parts.isEmpty ? stops : parts + ", " + stops
    return (isRepeating ? "repeating-" + name : name) + "(" + arguments + ")"
  }

  /// A radial gradient's shape and size, leaving out the defaults, `ellipse` and
  /// `farthest-corner`, and `circle` when one radius says it, as browsers write them; nil
  /// when both are left out.
  private static func shapeAndSize(_ radial: RadialGradient) -> String? {
    switch (radial.shape, radial.size) {
    case (_, .radius), (_, .radii): size(radial.size)
    case (.circle, .farthestCorner): "circle"
    case (.circle, _): "circle " + size(radial.size)
    case (.ellipse, .farthestCorner): nil
    case (.ellipse, _): size(radial.size)
    }
  }

  /// `at` and a position; nil for the center.
  private static func at(_ position: BackgroundPosition) -> String? {
    let center = LengthPercentage.percentage(percent: 50)
    guard position.horizontal != center || position.vertical != center else { return nil }
    return "at " + self.position(position)
  }

  /// The direction; nil for the default, `180deg` (`to bottom`).
  private static func direction(_ direction: GradientDirection) -> String? {
    switch direction {
    case .angle(let degrees):
      degrees == 180 ? nil : ComputedValueSerialization.number(degrees) + "deg"
    case .toward(let horizontal, let vertical):
      "to " + [horizontal?.rawValue, vertical?.rawValue].compactMap(\.self).joined(separator: " ")
    }
  }

  private static func size(_ size: RadialGradient.Size) -> String {
    switch size {
    case .closestCorner: "closest-corner"
    case .closestSide: "closest-side"
    case .farthestCorner: "farthest-corner"
    case .farthestSide: "farthest-side"
    case .radius(let pixels): ComputedValueSerialization.pixels(pixels)
    case .radii(let horizontal, let vertical):
      ComputedValueSerialization.lengthPercentage(horizontal) + " "
        + ComputedValueSerialization.lengthPercentage(vertical)
    }
  }

  private static func position(_ position: BackgroundPosition) -> String {
    ComputedValueSerialization.lengthPercentage(position.horizontal) + " "
      + ComputedValueSerialization.lengthPercentage(position.vertical)
  }

  private static func colorStops(_ stops: [ColorStop]) -> String {
    stops.map { stop in
      ComputedValueSerialization.color(stop.color)
        + (stop.position.map { " " + ComputedValueSerialization.lengthPercentage($0) } ?? "")
    }.joined(separator: ", ")
  }
}
