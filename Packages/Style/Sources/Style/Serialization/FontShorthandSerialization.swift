import StyleOutput

/// The `font` shorthand from its longhands (CSSOM, section 9; CSS Fonts 4, section 2.8): the
/// style, `small-caps`, weight, and width that are not `normal`, then the size, the line height
/// after a slash unless it is `normal`, and the families.
enum FontShorthandSerialization {
  /// The variant longhands the shorthand only resets, so it cannot be written unless they are
  /// `normal`.
  private static let resetOnly = [
    "font-variant-east-asian", "font-variant-emoji", "font-variant-ligatures",
    "font-variant-numeric", "font-variant-position",
  ]

  /// The shorthand's value as `getComputedStyle()` resolves it, or nil for any other name.
  /// `font-width` is the longhand `font-stretch` is the legacy name of (section 2.3.1), which
  /// `StyleProperty` has only by its old name.
  static func shorthandValue(of name: String, in style: ComputedStyle) -> String? {
    if name == "font-width" {
      return ComputedValueSerialization.value(of: .fontStretch, in: style)
    }
    guard name == "font" else { return nil }
    var longhands: [String: String] = [:]
    let properties: [StyleProperty] = [
      .fontStyle, .fontVariantCaps, .fontSize, .fontFamily, .fontVariantEastAsian,
      .fontVariantEmoji, .fontVariantLigatures, .fontVariantNumeric, .fontVariantPosition,
    ]
    for property in properties {
      longhands[property.rawValue] = ComputedValueSerialization.value(of: property, in: style)
    }
    longhands["font-weight"] =
      style.fontWeight == 400
      ? "normal" : ComputedValueSerialization.value(of: .fontWeight, in: style)
    let width = ComputedValueSerialization.value(of: .fontStretch, in: style)
    longhands["font-stretch"] =
      style.fontStretch == 100 ? "normal" : widthKeyword(style.fontStretch) ?? width
    longhands["line-height"] =
      style.lineHeight == .normal
      ? "normal" : ComputedValueSerialization.resolvedValue(of: .lineHeight, in: style)
    return shorthandValue(longhands: longhands)
  }

  /// The shorthand from its longhands' serialized values, by name (`font-stretch` for the
  /// width). Empty when a longhand holds a value the shorthand cannot set: a width that is not
  /// a keyword, a `font-variant-caps` other than `small-caps`, or another `font-variant-*`
  /// longhand that is not `normal`.
  static func shorthandValue(longhands: [String: String]) -> String {
    guard resetOnly.allSatisfy({ longhands[$0] == "normal" }) else { return "" }
    var parts: [String] = []
    for name in ["font-style", "font-variant-caps", "font-weight", "font-stretch"] {
      guard let value = longhands[name] else { return "" }
      if value == "normal" { continue }
      guard name != "font-variant-caps" || value == "small-caps" else { return "" }
      guard name != "font-stretch" || isWidthKeyword(value) else { return "" }
      parts.append(value)
    }
    guard let size = longhands["font-size"], let lineHeight = longhands["line-height"],
      let family = longhands["font-family"]
    else { return "" }
    parts.append(lineHeight == "normal" ? size : size + " / " + lineHeight)
    parts.append(family)
    return parts.joined(separator: " ")
  }

  private static func isWidthKeyword(_ value: String) -> Bool {
    FontProperties.widthKeywords[value] != nil
  }

  /// The `<font-width-css3>` keyword of a width percentage, if it has one.
  private static func widthKeyword(_ percentage: Double) -> String? {
    switch percentage {
    case 50: "ultra-condensed"
    case 62.5: "extra-condensed"
    case 75: "condensed"
    case 87.5: "semi-condensed"
    case 112.5: "semi-expanded"
    case 125: "expanded"
    case 150: "extra-expanded"
    case 200: "ultra-expanded"
    default: nil
    }
  }
}
