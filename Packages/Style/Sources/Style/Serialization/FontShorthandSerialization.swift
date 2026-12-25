import StyleOutput

/// The `font` shorthand from its longhands, as `getComputedStyle()` resolves it (CSSOM,
/// section 9; CSS Fonts 4, section 2.8): the style, `small-caps`, weight, and width that are
/// not `normal`, then the size, the line height after a slash unless it is `normal`, and the
/// families.
enum FontShorthandSerialization {
  /// The shorthand's value, or nil for any other name. Empty when the width has no keyword,
  /// or a `font-variant-*` longhand holds a value other than `small-caps`, which the shorthand
  /// cannot set. `font-width` is the longhand `font-stretch` is the
  /// legacy name of (section 2.3.1), which `StyleProperty` has only by its old name.
  static func shorthandValue(of name: String, in style: ComputedStyle) -> String? {
    if name == "font-width" {
      return ComputedValueSerialization.value(of: .fontStretch, in: style)
    }
    guard name == "font" else { return nil }
    var parts: [String] = []
    let fontStyle = ComputedValueSerialization.value(of: .fontStyle, in: style)
    if fontStyle != "normal" { parts.append(fontStyle) }
    switch variant(of: style) {
    case .some(""): break
    case .some(let caps): parts.append(caps)
    case nil: return ""
    }
    if style.fontWeight != 400 {
      parts.append(ComputedValueSerialization.value(of: .fontWeight, in: style))
    }
    if style.fontStretch != 100 {
      guard let keyword = widthKeyword(style.fontStretch) else { return "" }
      parts.append(keyword)
    }
    let size = ComputedValueSerialization.value(of: .fontSize, in: style)
    if style.lineHeight == .normal {
      parts.append(size)
    } else {
      let lineHeight = ComputedValueSerialization.resolvedValue(of: .lineHeight, in: style)
      parts.append(size + " / " + lineHeight)
    }
    parts.append(ComputedValueSerialization.value(of: .fontFamily, in: style))
    return parts.joined(separator: " ")
  }

  /// `<font-variant-css2>`, the only variants the shorthand can set: `small-caps`, empty for
  /// `normal`, or nil when a `font-variant-*` longhand holds anything else.
  private static func variant(of style: ComputedStyle) -> String? {
    let othersAreNormal =
      style.fontVariantEastAsian == .normal && style.fontVariantEmoji == .normal
      && style.fontVariantLigatures == .normal && style.fontVariantNumeric == .normal
      && style.fontVariantPosition == .normal
    guard othersAreNormal else { return nil }
    switch style.fontVariantCaps {
    case .normal: return ""
    case .smallCaps: return "small-caps"
    default: return nil
    }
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
