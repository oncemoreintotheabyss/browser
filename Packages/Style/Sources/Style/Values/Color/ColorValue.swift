import StyleOutput

/// A color in its own color space, as CSS Color 4 keeps it until it is
/// displayed: three components and alpha, each possibly missing (`none`,
/// section 4.4).
struct ColorValue: Hashable, Sendable {
  var space: ColorSpace
  /// The three components in the space's order; nil is missing.
  var components: [Double?]
  /// The alpha, from 0 to 1; nil is missing.
  var alpha: Double?

  init(space: ColorSpace, components: [Double?], alpha: Double?) {
    self.space = space
    self.components = components
    self.alpha = alpha
  }

  /// An sRGB color.
  init(_ color: AbsoluteColor) {
    self.init(space: .sRGB, components: [color.red, color.green, color.blue], alpha: color.alpha)
  }

  /// The components with missing ones as zero.
  var filledComponents: [Double] {
    components.map { $0 ?? 0 }
  }

  /// The color in `destination`: section 11.2, "convert a color". Missing
  /// components become zero; powerless components of a polar destination
  /// come out missing, with their chroma set to zero when it is barely
  /// above it (section 4.4.1). The alpha is kept, missing or not.
  func converted(to destination: ColorSpace) -> Self {
    guard destination != space else { return self }
    var result: [Double?] = Self.convert(filledComponents, from: space, to: destination).map {
      $0.isNaN ? nil : $0
    }
    if let hueIndex = destination.hueIndex, result[hueIndex] == nil {
      Self.zeroColorfulness(&result, in: destination)
    }
    return Self(space: destination, components: result, alpha: alpha)
  }

  /// HSL and HWB go to and from sRGB directly, which they are defined on,
  /// so that `hsl()` colors come out exact; everything else goes through
  /// XYZ.
  private static func convert(
    _ components: [Double], from source: ColorSpace, to destination: ColorSpace
  ) -> [Double] {
    switch (source, destination) {
    case (.hsl, .sRGB): PolarColor.hslToSRGB(components)
    case (.hwb, .sRGB): PolarColor.hwbToSRGB(components)
    case (.sRGB, .hsl): PolarColor.sRGBToHSL(components)
    case (.sRGB, .hwb): PolarColor.sRGBToHWB(components)
    default:
      ColorConversion.fromXYZ(ColorConversion.toXYZ(components, from: source), to: destination)
    }
  }

  /// `powerlessToMissing`'s adjustments next to a powerless hue.
  private static func zeroColorfulness(_ components: inout [Double?], in space: ColorSpace) {
    switch space {
    case .lch, .oklch:
      if let chroma = components[1], chroma > 0 { components[1] = 0 }
    case .hwb:
      guard let white = components[1], let black = components[2], white + black < 100 else {
        return
      }
      components[2] = 100 - white
    default:
      break
    }
  }

  /// The color as sRGB for `StyleOutput`, gamut mapped (section 14.2) and
  /// with a missing alpha as zero.
  var absolute: AbsoluteColor {
    let rgb = GamutMapping.sRGB(self)
    let opacity = min(max(alpha ?? 0, 0), 1)
    return AbsoluteColor(
      red: rgb[0], green: rgb[1], blue: rgb[2], alpha: opacity.isNaN ? 0 : opacity)
  }
}
