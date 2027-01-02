import CSSParser
import Infra
import StyleOutput

/// `<color>`, CSS Color 4, section 4.1, and CSS Color 5's `color-mix()`
/// (section 3), relative colors (section 4), and `light-dark()` (section
/// 7). Every color is converted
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
  /// What `currentcolor` inside a color function stands for, while a
  /// declaration holding one is parsed again at computed-value time; nil
  /// while parsing a stylesheet, when it is not known.
  @TaskLocal static var currentColor: AbsoluteColor?

  /// The element's used color scheme, which `light-dark()` and the system
  /// colors depend on, while a declaration holding one is parsed again at
  /// computed-value time; nil while parsing a stylesheet.
  @TaskLocal static var colorScheme: ColorScheme?

  /// The system colors the page sets for its links, known when
  /// `colorScheme` is.
  @TaskLocal static var linkColors = LinkColors()

  /// The color, `currentcolor` included.
  static func styleColor(_ value: CSSComponentValue) -> StyleColor? {
    if case .identifier(let name) = value.tokenKind, name.asciiLowercased() == "currentcolor" {
      return .currentColor
    }
    return Self.value(value).map { .absolute($0.absolute) }
  }

  /// The color in its own space. `currentcolor` is `currentColor`, and nil
  /// while that is not known, and so is a color mixed with or relative to
  /// it.
  static func value(_ value: CSSComponentValue) -> ColorValue? {
    switch value {
    case .token(let token):
      switch token.kind {
      case .hash(let digits, _): hexColor(digits).map(ColorValue.init)
      case .identifier(let name): keywordColor(name.asciiLowercased()).map(ColorValue.init)
      default: nil
      }
    case .function(let function):
      switch function.name.asciiLowercased() {
      case "alpha": AlphaFunction.parse(function)
      case "color-mix": ColorMix.parse(function)
      case "contrast-color": ContrastColor.parse(function)
      case "device-cmyk": ProfiledColor.deviceCMYK(function)?.naiveSRGB
      case "light-dark": lightDark(function)
      default: ColorFunction.parse(function)
      }
    case .block:
      nil
    }
  }

  /// `light-dark(<color>, <color>)` (CSS Color 5, section 7): the first
  /// color in a light used color scheme, the second in a dark one; nil
  /// while the scheme is not known.
  private static func lightDark(_ function: CSSFunction) -> ColorValue? {
    lightDarkChoice(function) { value($0) != nil }.flatMap(value)
  }

  /// Which of `light-dark()`'s two arguments the used color scheme picks,
  /// when both are colors as `isColor` says; nil while the scheme is not
  /// known.
  static func lightDarkChoice(
    _ function: CSSFunction, isColor: (CSSComponentValue) -> Bool
  ) -> CSSComponentValue? {
    let items = function.value.filter { !$0.isWhitespace }
    guard items.count == 3, items[1].tokenKind == .comma, let colorScheme,
      isColor(items[0]), isColor(items[2])
    else { return nil }
    return colorScheme == .dark ? items[2] : items[0]
  }

  /// Sections 6.1 to 6.4. A system color needs the used color scheme.
  private static func keywordColor(_ name: String) -> AbsoluteColor? {
    if name == "currentcolor" { return currentColor }
    if name == "transparent" { return .transparent }
    if let value = NamedColors.table[name] { return AbsoluteColor(rgb: value) }
    guard let colorScheme else { return nil }
    return linkColors[name] ?? SystemColors.color(named: name, in: colorScheme)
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
