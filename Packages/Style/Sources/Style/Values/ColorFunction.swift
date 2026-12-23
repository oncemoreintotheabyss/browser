import CSSParser
import StyleOutput

/// The color functions of CSS Color 4: `rgb()` and `rgba()` (section 5.1),
/// `hsl()` and `hsla()` (section 7), `hwb()` (section 8), `lab()`, `lch()`,
/// `oklab()`, and `oklch()` (section 9), and `color()` (section 10), in
/// their modern syntax (section 4.1.1), the legacy one where it exists
/// (section 4.1.2), and with CSS Color 5's relative color syntax (section
/// 4, `from <color>`). Each gives a color in its own space.
enum ColorFunction {
  /// One argument of a color function as written.
  enum Component: Equatable {
    case none
    case number(Double)
    case percentage(Double)
    /// A hue given as an angle, in degrees.
    case angle(Double)
  }

  static func parse(_ function: CSSFunction) -> ColorValue? {
    let name = function.name.lowercased()
    guard let space = functionSpaces[name],
      let arguments = Arguments(function.value, space: name == "color" ? nil : space)
    else { return nil }
    switch name {
    case "rgb", "rgba": return rgb(arguments)
    case "hsl", "hsla": return hsl(arguments)
    case "hwb": return arguments.isLegacy ? nil : polarSRGB(arguments, space: .hwb)
    default: return arguments.isLegacy ? nil : LabFunctions.parse(arguments)
    }
  }

  /// The space each function's components are in; `color()` names its own.
  private static let functionSpaces: [String: ColorSpace] = [
    "color": .sRGB, "hsl": .hsl, "hsla": .hsl, "hwb": .hwb, "lab": .lab, "lch": .lch,
    "oklab": .oklab, "oklch": .oklch, "rgb": .sRGB, "rgba": .sRGB,
  ]

  /// Section 5.1. Components are clamped to [0, 255] "at parsed-value
  /// time", except in a relative color; percentages run from 0% = 0 to
  /// 100% = 255.
  private static func rgb(_ arguments: Arguments) -> ColorValue? {
    let channels = arguments.channels
    if arguments.isLegacy {
      let allNumbers = channels.allSatisfy { if case .number = $0 { true } else { false } }
      let allPercentages = channels.allSatisfy {
        if case .percentage = $0 { true } else { false }
      }
      guard allNumbers || allPercentages else { return nil }
    }
    var values: [Double?] = []
    for channel in channels {
      let value: Double?
      switch channel {
      case .none: value = nil
      case .number(let number): value = number / 255
      case .percentage(let percent): value = percent / 100
      case .angle: return nil
      }
      values.append(arguments.origin == nil ? value.map(clampUnit) : value)
    }
    return ColorValue(
      space: .sRGB, components: values, alpha: arguments.alphaValue,
      isLegacy: arguments.origin == nil)
  }

  /// Section 7. Legacy syntax needs percentages for saturation and
  /// lightness; modern syntax takes numbers too.
  private static func hsl(_ arguments: Arguments) -> ColorValue? {
    if arguments.isLegacy {
      for channel in arguments.channels.dropFirst() {
        guard case .percentage = channel else { return nil }
      }
    }
    return polarSRGB(arguments, space: .hsl)
  }

  /// `hsl()` and `hwb()`: a hue, then two numbers or percentages whose
  /// percent reference range is 0 to 100. HSL's negative saturation is
  /// clamped to 0.
  private static func polarSRGB(_ arguments: Arguments, space: ColorSpace) -> ColorValue? {
    let channels = arguments.channels
    guard let hue = hue(channels[0]),
      let first = percentReference(channels[1]),
      let second = percentReference(channels[2])
    else { return nil }
    let saturation = space == .hsl ? first.map { max($0, 0) } : first
    return ColorValue(
      space: space, components: [hue, saturation, second], alpha: arguments.alphaValue,
      isLegacy: arguments.origin == nil)
  }

  /// `<hue>` in degrees (section 4.3), nil when missing. Nil overall for a
  /// percentage. An infinite hue, which a math function censors to the
  /// largest number, is 0.
  static func hue(_ component: Component) -> Double?? {
    switch component {
    case .none: .some(nil)
    case .number(let number), .angle(let number):
      Swift.abs(number) < .greatestFiniteMagnitude ? number : 0
    case .percentage: nil
    }
  }

  /// A number or percentage whose percent reference range is 0 to 100.
  private static func percentReference(_ component: Component) -> Double?? {
    switch component {
    case .none: .some(nil)
    case .number(let number), .percentage(let number): number
    case .angle: nil
    }
  }

  static func clampUnit(_ value: Double) -> Double {
    value.isNaN ? 0 : min(max(value, 0), 1)
  }
}
