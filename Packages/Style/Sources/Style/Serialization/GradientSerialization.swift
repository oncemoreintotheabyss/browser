import StyleOutput

/// Computed gradients as CSS text, with every part written out.
enum GradientSerialization {
  static func gradient(_ gradient: ImageGradient) -> String {
    switch gradient {
    case .conic(let conic):
      let stops = conic.stops.map { stop in
        ComputedValueSerialization.color(stop.color)
          + (stop.turns.map { " " + ComputedValueSerialization.number($0 * 360) + "deg" } ?? "")
      }
      return function("conic-gradient", conic.isRepeating) + "(from "
        + ComputedValueSerialization.number(conic.from) + "deg at " + position(conic.position)
        + ", " + stops.joined(separator: ", ") + ")"
    case .linear(let linear):
      return function("linear-gradient", linear.isRepeating) + "("
        + direction(linear.direction) + ", " + colorStops(linear.stops) + ")"
    case .radial(let radial):
      return function("radial-gradient", radial.isRepeating) + "(" + radial.shape.rawValue + " "
        + size(radial.size) + " at " + position(radial.position) + ", "
        + colorStops(radial.stops) + ")"
    }
  }

  private static func function(_ name: String, _ isRepeating: Bool) -> String {
    isRepeating ? "repeating-" + name : name
  }

  private static func direction(_ direction: GradientDirection) -> String {
    switch direction {
    case .angle(let degrees): ComputedValueSerialization.number(degrees) + "deg"
    case .toward(let horizontal, let vertical):
      "to " + [vertical?.rawValue, horizontal?.rawValue].compactMap(\.self).joined(separator: " ")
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
