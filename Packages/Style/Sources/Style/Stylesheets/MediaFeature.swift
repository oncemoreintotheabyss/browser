/// The media features of Media Queries 4 and 5, and what each is in this
/// browser's environment.
///
/// Range features compare numbers in a canonical unit (CSS pixels, dppx,
/// a ratio as a number). Discrete features have one keyword (or integer)
/// value here: a color screen (sections 5 and 6) with a fine pointer that
/// can hover (section 7), and no user preferences but the color scheme.
/// The color scheme and scripting come from `MediaEnvironment`.
enum MediaFeature: String {
  case anyHover = "any-hover"
  case anyPointer = "any-pointer"
  case aspectRatio = "aspect-ratio"
  case color
  case colorGamut = "color-gamut"
  case colorIndex = "color-index"
  case deviceAspectRatio = "device-aspect-ratio"
  case deviceHeight = "device-height"
  case deviceWidth = "device-width"
  case displayMode = "display-mode"
  case dynamicRange = "dynamic-range"
  case forcedColors = "forced-colors"
  case grid
  case height
  case hover
  case invertedColors = "inverted-colors"
  case monochrome
  case orientation
  case overflowBlock = "overflow-block"
  case overflowInline = "overflow-inline"
  case pointer
  case prefersColorScheme = "prefers-color-scheme"
  case prefersContrast = "prefers-contrast"
  case prefersReducedData = "prefers-reduced-data"
  case prefersReducedMotion = "prefers-reduced-motion"
  case prefersReducedTransparency = "prefers-reduced-transparency"
  case resolution
  case scan
  case scripting
  case update
  case videoDynamicRange = "video-dynamic-range"
  case width

  /// Whether the feature is a "range" feature, which takes `min-`, `max-`,
  /// and the range syntax (section 2.4.1).
  var isRange: Bool {
    switch self {
    case .aspectRatio, .color, .colorIndex, .deviceAspectRatio, .deviceHeight, .deviceWidth,
      .height, .monochrome, .resolution, .width:
      true
    default:
      false
    }
  }

  /// The value of a discrete feature here: section 2 of each feature.
  private func keyword(_ environment: MediaEnvironment) -> String? {
    switch self {
    case .anyHover, .hover: "hover"
    case .anyPointer, .pointer: "fine"
    case .colorGamut: "srgb"
    case .displayMode: "browser"
    case .dynamicRange, .videoDynamicRange: "standard"
    case .forcedColors, .invertedColors: "none"
    case .overflowBlock, .overflowInline: "scroll"
    case .prefersColorScheme: environment.preferredColorScheme.rawValue
    case .prefersContrast, .prefersReducedData, .prefersReducedMotion,
      .prefersReducedTransparency:
      "no-preference"
    case .scan: "progressive"
    case .scripting: environment.scripting.rawValue
    case .update: "fast"
    default: nil
    }
  }

  /// The value of a numeric feature here, in its canonical unit.
  private func number(_ environment: MediaEnvironment) -> Double? {
    switch self {
    case .aspectRatio, .deviceAspectRatio: environment.width / environment.height
    case .color: 8
    case .colorIndex, .grid, .monochrome: 0
    case .deviceHeight, .height: environment.height
    case .deviceWidth, .width: environment.width
    case .resolution: environment.resolution
    default: nil
    }
  }

  /// Section 2.4.2: true unless the value is 0 or `none`. A feature whose
  /// only value is `no-preference` is false too, as each of those
  /// features' definitions says.
  func isTrueInBooleanContext(_ environment: MediaEnvironment) -> Bool {
    if self == .orientation { return true }
    if let keyword = keyword(environment) {
      return keyword != "none" && keyword != "no-preference"
    }
    return number(environment).map { $0 != 0 } ?? false
  }

  func compare(_ comparison: MediaFeatureTest.Comparison, _ environment: MediaEnvironment)
    -> MediaTruth
  {
    if self == .orientation {
      guard comparison.relation == .equal, case .identifier(let value) = comparison.value else {
        return .unknown
      }
      let actual = environment.height >= environment.width ? "portrait" : "landscape"
      guard value == "portrait" || value == "landscape" else { return .unknown }
      return MediaTruth(value == actual)
    }
    if let keyword = keyword(environment) {
      guard comparison.relation == .equal, case .identifier(let value) = comparison.value else {
        return .unknown
      }
      return MediaTruth(value == keyword)
    }
    guard let actual = number(environment),
      let expected = canonicalNumber(comparison.value, environment)
    else { return .unknown }
    guard isRange || comparison.relation == .equal else { return .unknown }
    switch comparison.relation {
    case .equal: return MediaTruth(actual == expected)
    case .greater: return MediaTruth(actual > expected)
    case .greaterOrEqual: return MediaTruth(actual >= expected)
    case .less: return MediaTruth(actual < expected)
    case .lessOrEqual: return MediaTruth(actual <= expected)
    }
  }

  /// The value in this feature's canonical unit, or nil when it is of the
  /// wrong type for the feature.
  private func canonicalNumber(_ value: MediaFeatureValue, _ environment: MediaEnvironment)
    -> Double?
  {
    switch self {
    case .deviceHeight, .deviceWidth, .height, .width:
      return MediaLength.pixels(value, environment)
    case .aspectRatio, .deviceAspectRatio:
      switch value {
      case .number(let number) where number >= 0: return number
      case .ratio(let numerator, let denominator): return numerator / denominator
      default: return nil
      }
    case .resolution:
      return MediaLength.dotsPerPixel(value)
    default:
      guard case .number(let number) = value, number == number.rounded() else { return nil }
      return number
    }
  }
}
