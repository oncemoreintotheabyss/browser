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

  /// The red component, from 0 to 1.
  public var red: Double

  /// The green component, from 0 to 1.
  public var green: Double

  /// The blue component, from 0 to 1.
  public var blue: Double

  /// The opacity, from 0 (transparent) to 1 (opaque).
  public var alpha: Double

  /// Creates a color from its components.
  public init(red: Double, green: Double, blue: Double, alpha: Double) {
    self.red = red
    self.green = green
    self.blue = blue
    self.alpha = alpha
  }
}
