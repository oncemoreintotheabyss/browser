/// `lab()`, `lch()`, `oklab()`, and `oklch()` (CSS Color 4, sections 9.2
/// and 9.3) and `color()` (section 10.1), from their arguments.
enum LabFunctions {
  typealias Component = ColorFunction.Component

  static func parse(_ arguments: ColorFunction.Arguments) -> ColorValue? {
    guard let space = arguments.space else { return nil }
    let channels = arguments.channels
    let components: [Double?]
    switch space {
    case .lab, .oklab:
      // Lightness: 100% is 100 (or 1); a and b: 100% is 125 (or 0.4).
      let isOk = space == .oklab
      guard let lightness = value(channels[0], percent: isOk ? 0.01 : 1),
        let first = value(channels[1], percent: isOk ? 0.004 : 1.25),
        let second = value(channels[2], percent: isOk ? 0.004 : 1.25)
      else { return nil }
      components = [lightness.map { clamp($0, upTo: isOk ? 1 : 100) }, first, second]
    case .lch, .oklch:
      // Chroma: 100% is 150 (or 0.4), never negative.
      let isOk = space == .oklch
      guard let lightness = value(channels[0], percent: isOk ? 0.01 : 1),
        let chroma = value(channels[1], percent: isOk ? 0.004 : 1.5),
        let hue = ColorFunction.hue(channels[2])
      else { return nil }
      components = [
        lightness.map { clamp($0, upTo: isOk ? 1 : 100) }, chroma.map { max($0, 0) }, hue,
      ]
    default:
      // `color()`: 100% is 1, and values are not clamped.
      var values: [Double?] = []
      for channel in channels {
        guard let component = value(channel, percent: 0.01) else { return nil }
        values.append(component)
      }
      components = values
    }
    return ColorValue(space: space, components: components, alpha: arguments.alphaValue)
  }

  /// A number, or a percentage times `percent`; nil when missing, and nil
  /// overall for an angle.
  private static func value(_ component: Component, percent: Double) -> Double?? {
    switch component {
    case .none: .some(nil)
    case .number(let number): number
    case .percentage(let value): value * percent
    case .angle: nil
    }
  }

  private static func clamp(_ value: Double, upTo maximum: Double) -> Double {
    min(max(value, 0), maximum)
  }
}
