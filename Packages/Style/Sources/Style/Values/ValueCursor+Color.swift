import CSSParser
import StyleOutput

/// `<color>`, CSS Color 4, section 4.1, and CSS Color 5's `color-mix()`
/// (section 2) and relative colors (section 4). Every color is converted
/// to sRGB and gamut mapped (CSS Color 4, section 14.2) while parsing,
/// since `StyleOutput.AbsoluteColor` is sRGB; see Decisions in AGENT.md.
extension ValueCursor {
  mutating func consumeColor() -> StyleColor? {
    guard let value = next, let color = ColorParser.styleColor(value) else { return nil }
    position += 1
    return color
  }

  /// Section 5.2: 3, 4, 6, or 8 hexadecimal digits.
  static func hexColor(_ digits: String) -> AbsoluteColor? {
    ColorParser.hexColor(digits)
  }
}

/// Reads one `<color>` component value.
enum ColorParser {
  /// The color, `currentcolor` included.
  static func styleColor(_ value: CSSComponentValue) -> StyleColor? {
    if case .identifier(let name) = value.tokenKind, name.lowercased() == "currentcolor" {
      return .currentColor
    }
    return Self.value(value).map { .absolute($0.absolute) }
  }

  /// The color in its own space. Nil for `currentcolor`, which cannot be
  /// known while parsing, and so for a color mixed with or relative to it.
  static func value(_ value: CSSComponentValue) -> ColorValue? {
    switch value {
    case .token(let token):
      switch token.kind {
      case .hash(let digits, _): hexColor(digits).map(ColorValue.init)
      case .identifier(let name): keywordColor(name.lowercased()).map(ColorValue.init)
      default: nil
      }
    case .function(let function):
      if function.name.lowercased() == "color-mix" {
        ColorMix.parse(function)
      } else {
        ColorFunction.parse(function)
      }
    case .block:
      nil
    }
  }

  /// Sections 6.1 to 6.4, but `currentcolor`.
  private static func keywordColor(_ name: String) -> AbsoluteColor? {
    if name == "transparent" { return .transparent }
    if let value = NamedColors.table[name] { return AbsoluteColor(rgb: value) }
    return SystemColors.color(named: name)
  }

  static func hexColor(_ digits: String) -> AbsoluteColor? {
    let nibbles = digits.unicodeScalars.map(hexDigit)
    guard !nibbles.contains(nil) else { return nil }
    let values = nibbles.compactMap(\.self)
    let channels: [Double]
    switch values.count {
    case 3, 4:
      channels = values.map { Double($0 * 17) / 255 }
    case 6, 8:
      channels = stride(from: 0, to: values.count, by: 2).map {
        Double(values[$0] * 16 + values[$0 + 1]) / 255
      }
    default:
      return nil
    }
    return AbsoluteColor(
      red: channels[0],
      green: channels[1],
      blue: channels[2],
      alpha: channels.count == 4 ? channels[3] : 1
    )
  }

  private static func hexDigit(_ scalar: Unicode.Scalar) -> Int? {
    switch scalar {
    case "0"..."9": Int(scalar.value - 48)
    case "a"..."f": Int(scalar.value - 87)
    case "A"..."F": Int(scalar.value - 55)
    default: nil
    }
  }
}
