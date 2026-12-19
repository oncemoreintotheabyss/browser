import CSSParser
import Foundation
import Infra

/// A `<color>` as written, serialized as CSS Color 4, section 15,
/// "Serializing `<color>` Values", says for its declared value: in its own
/// color space, before gamut mapping, with out-of-range components kept.
public enum ColorSerialization {
  /// The serialization of `value`, or nil when it is not a color whose
  /// value is known while parsing (`currentcolor`, `light-dark()`, and
  /// colors relative to or mixed with them are known only when computed).
  ///
  /// - Keywords, hex colors, `rgb()`, `rgba()`, `hsl()`, `hsla()`, and
  ///   `hwb()` are sRGB colors in the legacy form, `rgb(r, g, b)` or
  ///   `rgba(r, g, b, a)`, with channels from 0 to 255 (section 15.2).
  /// - `lab()`, `lch()`, `oklab()`, and `oklch()` keep their function, and
  ///   `none` for a missing component (sections 15.3 and 15.4).
  /// - Everything else is `color(<space> c1 c2 c3)` (section 15.5), and
  ///   `device-cmyk()` and custom color spaces are `color(<profile> c1 c2
  ///   ...)` with their components clamped (CSS Color 5, section 11).
  ///
  /// Numbers have at most six decimals. An alpha of 1 is left out.
  ///
  /// Given a `colorScheme`, `light-dark()` and the system colors are known
  /// too, as they are for an element with that used color scheme.
  public static func serialization(
    of value: CSSComponentValue, colorScheme: ColorScheme? = nil
  ) -> String? {
    guard let colorScheme else { return serialized(value) }
    return ColorParser.$colorScheme.withValue(colorScheme) { serialized(value) }
  }

  private static func serialized(_ value: CSSComponentValue) -> String? {
    if let profiled = ProfiledColor.parse(value) ?? profiledLightDarkChoice(value) {
      return modern("color", profiled.components, alpha: profiled.alpha, space: profiled.profile)
    }
    guard let color = ColorParser.value(value) else { return nil }
    if isLegacy(value) {
      return legacy(color.converted(to: .sRGB))
    }
    switch color.space {
    case .lab, .oklab:
      return modern(color.space.rawValue, color.components, alpha: color.alpha)
    case .lch, .oklch:
      var components = color.components
      // Section 4.3: a hue is serialized normalized to [0, 360).
      components[2] = components[2].map { $0 - 360 * ($0 / 360).rounded(.down) }
      return modern(color.space.rawValue, components, alpha: color.alpha)
    case .hsl, .hwb:
      let sRGB = color.converted(to: .sRGB)
      return modern("color", sRGB.components, alpha: sRGB.alpha, space: ColorSpace.sRGB.rawValue)
    default:
      return modern("color", color.components, alpha: color.alpha, space: color.space.rawValue)
    }
  }

  /// The profiled color `light-dark()` picks, which keeps its profile as it
  /// does on its own; nil when the pick is another color, or nothing.
  private static func profiledLightDarkChoice(_ value: CSSComponentValue) -> ProfiledColor? {
    guard case .function(let function) = value, function.name.asciiLowercased() == "light-dark"
    else { return nil }
    let choice = ColorParser.lightDarkChoice(function) { argument in
      ProfiledColor.parse(argument) != nil || ColorParser.value(argument) != nil
    }
    return choice.flatMap(ProfiledColor.parse)
  }

  /// Whether the color is written in a form whose serialization is the
  /// legacy `rgb()` (section 15.2).
  private static func isLegacy(_ value: CSSComponentValue) -> Bool {
    switch value {
    case .token(let token):
      switch token.kind {
      case .hash, .identifier: true
      default: false
      }
    case .function(let function):
      ["hsl", "hsla", "hwb", "rgb", "rgba"].contains(function.name.lowercased())
    case .block:
      false
    }
  }

  /// `rgb(r, g, b)`, or `rgba(r, g, b, a)` when not opaque. A missing
  /// component or alpha is zero.
  private static func legacy(_ color: ColorValue) -> String {
    let channels = color.filledComponents.map { number($0 * 255) }.joined(separator: ", ")
    let alpha = color.alpha ?? 0
    guard alpha < 1 else { return "rgb(\(channels))" }
    return "rgba(\(channels), \(number(alpha)))"
  }

  /// `name(c1 c2 c3 / alpha)`, or `color(space c1 c2 c3 / alpha)` when
  /// given a space; `none` for a missing component or alpha.
  private static func modern(
    _ name: String,
    _ components: [Double?],
    alpha: Double?,
    space: String? = nil
  ) -> String {
    var parts = space.map { [$0] } ?? []
    parts += components.map { $0.map(number) ?? "none" }
    switch alpha {
    case .none: parts += ["/", "none"]
    case .some(let opacity) where opacity < 1: parts += ["/", number(opacity)]
    default: break
    }
    return "\(name)(\(parts.joined(separator: " ")))"
  }

  /// A number with at most six decimals and no trailing zeros, and 0 for
  /// negative zero.
  static func number(_ value: Double) -> String {
    if value.isNaN { return "0" }
    if value.isInfinite { return value > 0 ? "infinity" : "-infinity" }
    var text = String(format: "%.6f", value)
    while text.hasSuffix("0") { text.removeLast() }
    if text.hasSuffix(".") { text.removeLast() }
    return text == "-0" ? "0" : text
  }
}
