/// The color spaces a `<color>` can be written in, and in which colors can
/// be mixed: CSS Color 4, sections 5 to 10, and CSS Color 5, section 3.
enum ColorSpace: String, CaseIterable, Sendable {
  case a98RGB = "a98-rgb"
  case displayP3 = "display-p3"
  case displayP3Linear = "display-p3-linear"
  case hsl
  case hwb
  case lab
  case lch
  case oklab
  case oklch
  case prophotoRGB = "prophoto-rgb"
  case rec2020
  case sRGB = "srgb"
  case sRGBLinear = "srgb-linear"
  case xyzD50 = "xyz-d50"
  case xyzD65 = "xyz-d65"

  /// A `<predefined-rgb>` or `<xyz-space>` of `color()` (section 10.1),
  /// or a `<color-space>` of `<color-interpolation-method>` (section 13.3)
  /// when `isInterpolation`. `xyz` is `xyz-d65`.
  static func named(_ name: String, isInterpolation: Bool = false) -> Self? {
    let lowercased = name.lowercased()
    if lowercased == "xyz" { return .xyzD65 }
    guard let space = Self(rawValue: lowercased) else { return nil }
    return isInterpolation || !space.isFunction ? space : nil
  }

  /// Whether the space has a function of its own and is not a space of
  /// `color()`.
  var isFunction: Bool {
    switch self {
    case .hsl, .hwb, .lab, .lch, .oklab, .oklch: true
    default: false
    }
  }

  /// The index of the hue component of a cylindrical polar space.
  var hueIndex: Int? {
    switch self {
    case .hsl, .hwb: 0
    case .lch, .oklch: 2
    default: nil
    }
  }

  /// The kinds of component for carrying missing components forward
  /// (section 13.4, "analogous components"), in order; nil for
  /// whiteness and blackness, which have no analogs.
  var analogousComponents: [AnalogousComponent?] {
    switch self {
    case .hsl: [.hue, .colorfulness, .lightness]
    case .hwb: [.hue, nil, nil]
    case .lab, .oklab: [.lightness, .opponentA, .opponentB]
    case .lch, .oklch: [.lightness, .colorfulness, .hue]
    default: [.red, .green, .blue]
    }
  }

  enum AnalogousComponent: Sendable {
    case blue, colorfulness, green, hue, lightness, opponentA, opponentB, red
  }

  /// The keywords relative color syntax gives the space's components
  /// (CSS Color 5, section 4).
  var componentKeywords: [String] {
    switch self {
    case .hsl: ["h", "s", "l"]
    case .hwb: ["h", "w", "b"]
    case .lab, .oklab: ["l", "a", "b"]
    case .lch, .oklch: ["l", "c", "h"]
    case .xyzD50, .xyzD65: ["x", "y", "z"]
    default: ["r", "g", "b"]
    }
  }
}
