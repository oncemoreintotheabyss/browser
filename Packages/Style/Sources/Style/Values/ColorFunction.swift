import CSSParser
import StyleOutput

/// The color functions that resolve to sRGB: `rgb()` and `rgba()` (CSS
/// Color 4, section 5.1), `hsl()` and `hsla()` (section 7), and `hwb()`
/// (section 8), in their modern syntax (section 4.1.1) and, for the first
/// four, the legacy comma-separated one (section 4.1.2).
enum ColorFunction {
  /// One argument of a color function as written.
  enum Component: Equatable {
    case none
    case number(Double)
    case percentage(Double)
    /// A hue given as an angle, in degrees.
    case angle(Double)
  }

  static func parse(_ function: CSSFunction) -> AbsoluteColor? {
    guard let arguments = Arguments(function.value) else { return nil }
    switch function.name.lowercased() {
    case "hsl", "hsla": return hsl(arguments)
    case "hwb": return arguments.isLegacy ? nil : hwb(arguments)
    case "rgb", "rgba": return rgb(arguments)
    default: return nil
    }
  }

  /// Section 5.1. Components are clamped to [0, 255] and alpha to [0, 1]
  /// "at parsed-value time"; percentages run from 0% = 0 to 100% = 255.
  private static func rgb(_ arguments: Arguments) -> AbsoluteColor? {
    let channels = arguments.channels
    if arguments.isLegacy {
      let allNumbers = channels.allSatisfy { if case .number = $0 { true } else { false } }
      let allPercentages = channels.allSatisfy {
        if case .percentage = $0 { true } else { false }
      }
      guard allNumbers || allPercentages else { return nil }
    }
    var values: [Double] = []
    for channel in channels {
      switch channel {
      case .none: values.append(0)
      case .number(let number): values.append(number / 255)
      case .percentage(let percent): values.append(percent / 100)
      case .angle: return nil
      }
    }
    guard let alpha = arguments.alphaValue else { return nil }
    return AbsoluteColor(
      red: clampUnit(values[0]),
      green: clampUnit(values[1]),
      blue: clampUnit(values[2]),
      alpha: alpha
    )
  }

  /// Section 7. Legacy syntax needs percentages for saturation and
  /// lightness; modern syntax takes numbers too. Negative saturation is
  /// clamped to 0.
  private static func hsl(_ arguments: Arguments) -> AbsoluteColor? {
    let channels = arguments.channels
    guard let hue = hue(channels[0]) else { return nil }
    if arguments.isLegacy {
      for channel in channels.dropFirst() {
        guard case .percentage = channel else { return nil }
      }
    }
    guard let saturation = percentReference(channels[1]),
      let lightness = percentReference(channels[2]),
      let alpha = arguments.alphaValue
    else { return nil }
    let rgb = hslToRGB(hue: hue, saturation: max(saturation, 0), lightness: lightness)
    return AbsoluteColor(
      red: clampUnit(rgb[0]),
      green: clampUnit(rgb[1]),
      blue: clampUnit(rgb[2]),
      alpha: alpha
    )
  }

  /// Section 8, with the conversion of section 8.1.
  private static func hwb(_ arguments: Arguments) -> AbsoluteColor? {
    let channels = arguments.channels
    guard let hue = hue(channels[0]),
      let whiteness = percentReference(channels[1]),
      let blackness = percentReference(channels[2]),
      let alpha = arguments.alphaValue
    else { return nil }
    let white = whiteness / 100
    let black = blackness / 100
    if white + black >= 1 {
      let gray = white / (white + black)
      return AbsoluteColor(red: gray, green: gray, blue: gray, alpha: alpha)
    }
    let rgb = hslToRGB(hue: hue, saturation: 100, lightness: 50)
    let scale = 1 - white - black
    return AbsoluteColor(
      red: clampUnit(rgb[0] * scale + white),
      green: clampUnit(rgb[1] * scale + white),
      blue: clampUnit(rgb[2] * scale + white),
      alpha: alpha
    )
  }

  /// Section 7.1, `hslToRgb`, with saturation and lightness from 0 to 100.
  /// The result is red, green, and blue, unclamped.
  static func hslToRGB(hue: Double, saturation: Double, lightness: Double) -> [Double] {
    let saturation = saturation / 100
    let lightness = lightness / 100
    func channel(_ offset: Double) -> Double {
      let position = (offset + hue / 30).truncatingRemainder(dividingBy: 12)
      let amount = saturation * min(lightness, 1 - lightness)
      return lightness - amount * max(-1, min(position - 3, 9 - position, 1))
    }
    return [channel(0), channel(8), channel(4)]
  }

  /// `<hue>` in degrees, normalized to [0, 360) (section 4.3). A missing
  /// hue behaves as zero (section 4.4).
  private static func hue(_ component: Component) -> Double? {
    let degrees: Double
    switch component {
    case .none: degrees = 0
    case .number(let number), .angle(let number): degrees = number
    case .percentage: return nil
    }
    guard degrees.isFinite else { return 0 }
    let normalized = degrees.truncatingRemainder(dividingBy: 360)
    return normalized < 0 ? normalized + 360 : normalized
  }

  /// A number or percentage whose percent reference range is 0 to 100.
  private static func percentReference(_ component: Component) -> Double? {
    switch component {
    case .none: 0
    case .number(let number), .percentage(let number): number
    case .angle: nil
    }
  }

  static func clampUnit(_ value: Double) -> Double {
    value.isNaN ? 0 : min(max(value, 0), 1)
  }
}
