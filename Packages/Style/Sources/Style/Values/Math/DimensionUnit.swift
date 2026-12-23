/// The units of the dimensions other than `<length>`: CSS Values 4,
/// section 7, and `fr` (CSS Grid 1, section 7.2.3).
enum DimensionUnit {
  /// A dimension's base type and how many canonical units one of `unit`
  /// is: degrees for `<angle>` (section 7.1), seconds for `<time>` (7.2),
  /// hertz for `<frequency>` (7.3), dots per pixel for `<resolution>`
  /// (7.4), and `fr` for `<flex>`. Nil for an unknown unit; lengths are
  /// `LengthUnit`'s.
  static func canonical(_ unit: String) -> (type: CalculationType.BaseType, factor: Double)? {
    switch unit.lowercased() {
    case "deg": (.angle, 1)
    case "grad": (.angle, 0.9)
    case "rad": (.angle, 180 / .pi)
    case "turn": (.angle, 360)
    case "s": (.time, 1)
    case "ms": (.time, 0.001)
    case "hz": (.frequency, 1)
    case "khz": (.frequency, 1000)
    case "dppx", "x": (.resolution, 1)
    case "dpi": (.resolution, 1.0 / 96)
    case "dpcm": (.resolution, 2.54 / 96)
    case "fr": (.flex, 1)
    default: nil
    }
  }

  /// The canonical unit of a base type other than length and percent.
  static func canonicalUnit(of base: CalculationType.BaseType) -> CalculationNode.CanonicalUnit? {
    switch base {
    case .angle: .degrees
    case .flex: .flex
    case .frequency: .hertz
    case .length, .percent: nil
    case .resolution: .dotsPerPixel
    case .time: .seconds
    }
  }
}
