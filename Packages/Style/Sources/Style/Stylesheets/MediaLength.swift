/// Lengths and resolutions in media queries, outside any element.
enum MediaLength {
  /// A `<length>` in CSS pixels. Font-relative units use the initial font
  /// (CSS Values 4, section 6.1.1); viewport units use the viewport.
  static func pixels(_ value: MediaFeatureValue, _ environment: MediaEnvironment) -> Double? {
    switch value {
    case .number(let number) where number == 0:
      return 0
    case .dimension(let number, let unitName):
      guard let unit = LengthUnit(unit: unitName) else { return nil }
      let fontSize = environment.initialFontSize
      let context = LengthContext(
        fontSize: fontSize,
        rootFontSize: fontSize,
        lineHeight: fontSize * FontMetrics.fallback.normalLineHeight,
        rootLineHeight: fontSize * FontMetrics.fallback.normalLineHeight,
        viewportWidth: environment.width,
        viewportHeight: environment.height
      )
      return number * context.pixels(per: unit)
    default:
      return nil
    }
  }

  /// A `<resolution>` in dots per CSS pixel: CSS Values 4, section 7.4.
  /// `infinite` is larger than any other.
  static func dotsPerPixel(_ value: MediaFeatureValue) -> Double? {
    switch value {
    case .dimension(let number, let unit):
      switch unit.lowercased() {
      case "dpcm": return number * 2.54 / 96
      case "dpi": return number / 96
      case "dppx", "x": return number
      default: return nil
      }
    case .identifier("infinite"):
      return .infinity
    default:
      return nil
    }
  }
}
