/// A color with every component known: the computed value of `color`, and of
/// any other color property that is not `currentcolor`.
///
/// Components are sRGB, each from 0 to 1, not premultiplied by alpha. The
/// fields are those of the display list's color, so Paint maps one to the
/// other field for field. Wide-gamut colors will arrive as a color space
/// field that defaults to sRGB.
///
/// [CSS Color 4, section 4](https://drafts.csswg.org/css-color-4/#color-syntax)
public struct AbsoluteColor: Sendable, Hashable, Codable {
  /// Opaque black, the value this project gives `CanvasText`.
  public static let black = Self(red: 0, green: 0, blue: 0, alpha: 1)

  /// Fully transparent black, the keyword `transparent`.
  public static let transparent = Self(red: 0, green: 0, blue: 0, alpha: 0)

  /// Opaque white, the initial value of `lighting-color`.
  public static let white = Self(red: 1, green: 1, blue: 1, alpha: 1)

  /// The red component, from 0 to 1.
  public var red: Double

  /// The green component, from 0 to 1.
  public var green: Double

  /// The blue component, from 0 to 1.
  public var blue: Double

  /// The opacity, from 0 (transparent) to 1 (opaque).
  public var alpha: Double

  /// Whether the color was written in a legacy sRGB syntax (a named color, a
  /// hex color, or `rgb()`, `hsl()`, or `hwb()` not relative to another
  /// color), which serializes as `rgb()`. Any other color whose components
  /// are sRGB, such as `color(srgb …)`, a `color-mix()` in an sRGB space, or
  /// a relative `rgb()`, serializes as `color(srgb …)`. Painting ignores it.
  ///
  /// [CSS Color 4, section 15](https://drafts.csswg.org/css-color-4/#serializing-color-values)
  ///
  /// In JSON: `"legacy": false`, absent when true.
  public var isLegacy: Bool

  /// Creates a color from its components.
  public init(red: Double, green: Double, blue: Double, alpha: Double, isLegacy: Bool = true) {
    self.red = red
    self.green = green
    self.blue = blue
    self.alpha = alpha
    self.isLegacy = isLegacy
  }

  private enum CodingKeys: String, CodingKey {
    case red, green, blue, alpha
    case isLegacy = "legacy"
  }

  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    red = try container.decode(Double.self, forKey: .red)
    green = try container.decode(Double.self, forKey: .green)
    blue = try container.decode(Double.self, forKey: .blue)
    alpha = try container.decode(Double.self, forKey: .alpha)
    isLegacy = try container.decodeIfPresent(Bool.self, forKey: .isLegacy) ?? true
  }

  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(red, forKey: .red)
    try container.encode(green, forKey: .green)
    try container.encode(blue, forKey: .blue)
    try container.encode(alpha, forKey: .alpha)
    if !isLegacy {
      try container.encode(false, forKey: .isLegacy)
    }
  }
}
