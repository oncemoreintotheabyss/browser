import CSSParser
import StyleOutput

/// `<color>`, CSS Color 4, section 4.1, for the colors that resolve to
/// sRGB: hex colors, `rgb()`, `rgba()`, `hsl()`, `hsla()`, `hwb()`, named
/// colors, `transparent`, `currentcolor`, and the system colors.
///
/// `lab()`, `lch()`, `oklab()`, `oklch()`, and `color()` are not parsed,
/// so a declaration using them is invalid here; see Decisions in AGENT.md.
extension ValueCursor {
  mutating func consumeColor() -> StyleColor? {
    guard let value = next, let color = Self.color(value) else { return nil }
    position += 1
    return color
  }

  private static func color(_ value: CSSComponentValue) -> StyleColor? {
    switch value {
    case .token(let token):
      switch token.kind {
      case .hash(let digits, _): hexColor(digits).map(StyleColor.absolute)
      case .identifier(let name): keywordColor(name.lowercased())
      default: nil
      }
    case .function(let function):
      ColorFunction.parse(function).map(StyleColor.absolute)
    case .block:
      nil
    }
  }

  /// Sections 6.1 to 6.4.
  private static func keywordColor(_ name: String) -> StyleColor? {
    switch name {
    case "currentcolor": return .currentColor
    case "transparent": return .transparent
    default: break
    }
    if let value = NamedColors.table[name] {
      return .absolute(AbsoluteColor(rgb: value))
    }
    return SystemColors.color(named: name).map(StyleColor.absolute)
  }

  /// Section 5.2: 3, 4, 6, or 8 hexadecimal digits.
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
