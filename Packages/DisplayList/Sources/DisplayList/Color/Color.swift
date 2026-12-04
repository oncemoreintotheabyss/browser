/// A color: three components and an alpha in a named color space.
///
/// Components are not premultiplied by alpha. In ``ColorSpace/srgb`` each
/// runs from 0 to 1 and is gamma-encoded, so CSS `rgb(255 128 0)` is
/// `Color(red: 1, green: 128.0 / 255.0, blue: 0)`. Alpha runs from 0
/// (transparent) to 1 (opaque) and consumers clamp it to that range.
public struct Color: Sendable, Hashable, Codable {
  /// Opaque black.
  public static let black = Self(red: 0, green: 0, blue: 0)

  /// Opaque white.
  public static let white = Self(red: 1, green: 1, blue: 1)

  /// Fully transparent black: CSS `transparent`.
  public static let transparent = Self(red: 0, green: 0, blue: 0, alpha: 0)

  /// The red component.
  public var red: Double

  /// The green component.
  public var green: Double

  /// The blue component.
  public var blue: Double

  /// The opacity, from 0 (transparent) to 1 (opaque).
  public var alpha: Double

  /// The color space the three components are measured in.
  public var colorSpace: ColorSpace

  /// Creates a color from its components. Opaque sRGB unless said otherwise.
  public init(
    red: Double,
    green: Double,
    blue: Double,
    alpha: Double = 1,
    colorSpace: ColorSpace = .srgb
  ) {
    self.red = red
    self.green = green
    self.blue = blue
    self.alpha = alpha
    self.colorSpace = colorSpace
  }
}
